(* Gcloud_oauth offline, pure: Desktop app client files, Google's
   authorization URL with openapi-oauth2, grants of exchanged tokens, the
   account check, the errors. Natively, and in JavaScript (the same
   output). *)

module A = Gcloud_auth
module G = Gcloud_oauth
module O = Openapi_oauth2

let pp_error e = Format.asprintf "%a" A.pp_error e

(* Deterministic bytes, for outputs that do not change: not random. *)
let counter seed =
  let c = ref seed in
  fun n ->
    String.init n (fun _ ->
        incr c;
        Char.chr (!c * 37 land 255))

let secret = "GOCSPX-test-secret"
let markers = [ secret; "4/0Atest-code"; "1//refresh"; "ya29.secret" ]

let check_no_secret what s =
  List.iter
    (fun x ->
      let n = String.length x and m = String.length s in
      let rec has i = i + n <= m && (String.sub s i n = x || has (i + 1)) in
      if has 0 then Printf.printf "LEAK in %s: %s\n" what x)
    markers

let client_json ?(extra = "")
    ?(auth_uri = "https://accounts.google.com/o/oauth2/auth")
    ?(token_uri = "https://oauth2.googleapis.com/token") () =
  Printf.sprintf
    {|{"installed":{"client_id":"123-abc.apps.googleusercontent.com","project_id":"proj","auth_uri":"%s","token_uri":"%s","auth_provider_x509_cert_url":"https://www.googleapis.com/oauth2/v1/certs","client_secret":"%s","redirect_uris":["http://localhost"]%s}}|}
    auth_uri token_uri secret extra

let no_env _ = None

let client ?now () =
  match G.client_of_string ~getenv:no_env ?now (client_json ()) with
  | Ok c -> c
  | Error e -> failwith (pp_error e)

let client_files () =
  print_endline "== client files";
  let show what ?trust_urls ?universe_domain ?(getenv = no_env) s =
    match G.client_of_string ?trust_urls ?universe_domain ~getenv s with
    | Ok c ->
        Printf.printf "%s: client %s, project %s\n" what (G.client_id c)
          (Option.value ~default:"-" (G.project_id c))
    | Error e ->
        let m = pp_error e in
        check_no_secret what m;
        Printf.printf "%s: %s\n" what m
  in
  show "desktop" (client_json ());
  show "v2 auth_uri, older token_uri"
    (client_json ~auth_uri:"https://accounts.google.com/o/oauth2/v2/auth"
       ~token_uri:"https://accounts.google.com/o/oauth2/token" ());
  show "token_uri elsewhere"
    (client_json ~token_uri:"https://evil.example/token?key=SECRET" ());
  show "token_uri elsewhere, trusted" ~trust_urls:true
    (client_json ~token_uri:"https://evil.example/token" ());
  show "auth_uri elsewhere"
    (client_json
       ~auth_uri:"https://accounts.google.com.evil.example/o/oauth2/auth" ());
  show "auth_uri over http"
    (client_json ~auth_uri:"http://accounts.google.com/o/oauth2/auth" ());
  show "web client"
    {|{"web":{"client_id":"x","client_secret":"GOCSPX-test-secret"}}|};
  show "no secret" {|{"installed":{"client_id":"x"}}|};
  show "not a client file" {|{"type":"authorized_user"}|};
  show "not JSON" "GOCSPX-test-secret";
  show "another universe"
    (client_json ~extra:{|,"universe_domain":"example.test"|} ());
  show "another universe, expected" ~universe_domain:"example.test"
    (client_json ~extra:{|,"universe_domain":"example.test"|} ());
  show "caller in another universe"
    ~getenv:(function
      | "GOOGLE_CLOUD_UNIVERSE_DOMAIN" -> Some "example.test" | _ -> None)
    (client_json ())

let pct_decode s =
  let b = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      match s.[i] with
      | '%' when i + 2 < String.length s ->
          Buffer.add_char b
            (Char.chr (int_of_string ("0x" ^ String.sub s (i + 1) 2)));
          go (i + 3)
      | c ->
          Buffer.add_char b c;
          go (i + 1)
  in
  go 0;
  Buffer.contents b

let query_of url =
  match String.index_opt url '?' with
  | None -> []
  | Some i ->
      List.map
        (fun kv ->
          match String.index_opt kv '=' with
          | Some j ->
              ( String.sub kv 0 j,
                pct_decode (String.sub kv (j + 1) (String.length kv - j - 1)) )
          | None -> (kv, ""))
        (String.split_on_char '&'
           (String.sub url (i + 1) (String.length url - i - 1)))

let url () =
  print_endline "== the authorization URL";
  let s =
    O.start ~random:(counter 0) ~redirect_uri:"http://127.0.0.1:43210/"
      ~scope:[ "https://www.googleapis.com/auth/gmail.readonly"; "openid" ]
      ~params:(G.params ~login_hint:"user@example.com" ~prompt:[ "consent" ] ())
      (G.oauth_client (client ()))
  in
  print_endline (List.hd (String.split_on_char '?' (O.url s)));
  List.iter (fun (k, v) -> Printf.printf "  %s = %s\n" k v) (query_of (O.url s));
  check_no_secret "URL" (O.url s);
  let p what l =
    Printf.printf "%s: %s\n" what
      (String.concat "&" (List.map (fun (k, v) -> k ^ "=" ^ v) l))
  in
  p "params ()" (G.params ());
  p "params ~prompt:[consent; select_account]"
    (G.params ~prompt:[ "consent"; "select_account" ] ());
  Printf.printf "client id: %s\n" (O.client_id (G.oauth_client (client ())))

(* Tokens as the exchange gives them. *)
let token ?refresh ?scope ?id_token ?(expires = Some 1_800_003_600.) access =
  {
    O.access_token = access;
    token_type = "Bearer";
    expires_at = Option.bind expires Ptime.of_float_s;
    refresh_token = refresh;
    refresh_token_expires_at = None;
    scope;
    id_token;
  }

let t0 = 1_800_000_000.

(* An ID token as Google's token endpoint returns it (the signature not
   checked). *)
let id_token ?(aud = "123-abc.apps.googleusercontent.com")
    ?(iss = "https://accounts.google.com") ?(exp = t0 +. 3600.) ?email
    ?(verified = true) ?(extra = "") sub =
  let b64 = Openapi_oauth2.Jwt.base64url in
  b64 {|{"alg":"RS256","kid":"k","typ":"JWT"}|}
  ^ "."
  ^ b64
      (Printf.sprintf {|{"iss":"%s","aud":%s,"sub":"%s","exp":%.0f%s%s}|} iss
         (if String.starts_with ~prefix:"[" aud then aud
          else Printf.sprintf "%S" aud)
         sub exp
         (match email with
         | Some e ->
             Printf.sprintf {|,"email":"%s","email_verified":%b|} e verified
         | None -> "")
         extra)
  ^ ".sig"

let grants () =
  print_endline "== grants";
  let c = client ~now:(fun () -> t0) () in
  let show what t =
    match G.grant c t with
    | Error e ->
        let m = pp_error e in
        check_no_secret what m;
        Printf.printf "%s: %s\n" what m
    | Ok (g : A.Consent.grant) ->
        Printf.printf
          "%s: client %s, refresh %s, first token %s expiring at %s, scopes \
           [%s], %s\n"
          what g.user.client_id g.user.refresh_token g.token.token
          (match g.token.expiry with
          | Some e -> Printf.sprintf "t0%+.0f" (e -. t0)
          | None -> "-")
          (String.concat "; " g.granted_scopes)
          (match g.identity with
          | None -> "no identity"
          | Some i ->
              Printf.sprintf "sub %s, email %s%s, hd %s" i.sub
                (Option.value i.email ~default:"-")
                (if i.email_verified then " (verified)" else "")
                (Option.value i.hosted_domain ~default:"-"));
        Printf.printf "  the secret in the user credentials: %b\n"
          (g.user.client_secret = secret)
  in
  show "a grant"
    (token ~refresh:"1//refresh" ~scope:"openid  email " "ya29.first");
  show "no refresh token" (token "ya29.first");
  show "no scope, no expiry"
    (token ~refresh:"1//refresh" ~expires:None "ya29.first");
  show "an identity"
    (token ~refresh:"1//refresh" ~scope:"openid email"
       ~id_token:
         (id_token ~email:"user@example.com" ~extra:{|,"hd":"example.com"|}
            "1001")
       "ya29.first");
  show "an audience list"
    (token ~refresh:"1//refresh"
       ~id_token:
         (id_token ~aud:{|["other","123-abc.apps.googleusercontent.com"]|}
            "1001")
       "ya29.first");
  show "an audience list, azp this client"
    (token ~refresh:"1//refresh"
       ~id_token:
         (id_token ~aud:{|["other","123-abc.apps.googleusercontent.com"]|}
            ~extra:{|,"azp":"123-abc.apps.googleusercontent.com"|} "1001")
       "ya29.first");
  show "one audience, azp another client"
    (token ~refresh:"1//refresh"
       ~id_token:(id_token ~extra:{|,"azp":"other"|} "1001")
       "ya29.first");
  let raw_id_token ~exp =
    Printf.sprintf "%s.%s.sig"
      (Openapi_oauth2.Jwt.base64url {|{"alg":"RS256"}|})
      (Openapi_oauth2.Jwt.base64url
         (Printf.sprintf
            {|{"iss":"accounts.google.com","aud":"123-abc.apps.googleusercontent.com","sub":"1001","exp":%s,"email":"u@example.com","email_verified":"true"}|}
            exp))
  in
  show "email_verified as a string"
    (token ~refresh:"1//refresh"
       ~id_token:(raw_id_token ~exp:(Printf.sprintf "%.0f" (t0 +. 60.)))
       "ya29.first");
  show "exp as a string"
    (token ~refresh:"1//refresh"
       ~id_token:(raw_id_token ~exp:(Printf.sprintf "\"%.0f\"" (t0 +. 60.)))
       "ya29.first");
  show "an empty sub"
    (token ~refresh:"1//refresh" ~id_token:(id_token "") "ya29.first");
  show "an empty email"
    (token ~refresh:"1//refresh"
       ~id_token:(id_token ~email:"" "1001")
       "ya29.first");
  show "an expired ID token"
    (token ~refresh:"1//refresh"
       ~id_token:(id_token ~exp:(t0 -. 1.) "1001")
       "ya29.first");
  show "an ID token of another client"
    (token ~refresh:"1//refresh"
       ~id_token:(id_token ~aud:"other" "1001")
       "ya29.first");
  show "an ID token of another issuer"
    (token ~refresh:"1//refresh"
       ~id_token:(id_token ~iss:"https://evil.example" "1001")
       "ya29.first");
  show "an ID token that does not decode"
    (token ~refresh:"1//refresh" ~id_token:"x.y.z" "ya29.first")

let login_hints () =
  print_endline "== the account that consented";
  let c = client ~now:(fun () -> t0) () in
  let grant id =
    match G.grant c (token ~refresh:"1//refresh" ?id_token:id "ya29.first") with
    | Ok g -> g
    | Error e -> failwith (pp_error e)
  in
  let check what hint g =
    match G.check_login_hint ~login_hint:hint g with
    | Ok () -> Printf.printf "  %s, login_hint %s: the same account\n" what hint
    | Error e ->
        let m = pp_error e in
        check_no_secret what m;
        Printf.printf "  %s, login_hint %s: %s\n" what hint m
  in
  List.iter
    (fun (what, id) ->
      let g = grant id in
      List.iter (fun hint -> check what hint g) [ "User@Example.com"; "1001" ])
    [
      ("user", Some (id_token ~email:"user@example.com" "1001"));
      ("other", Some (id_token ~email:"other\\u001b[31m@example.com" "1002"));
      ( "unverified",
        Some (id_token ~email:"user@example.com" ~verified:false "1001") );
      ("no email", Some (id_token "1001"));
      ("no ID token", None);
    ]

let errors () =
  print_endline "== errors";
  let show what e =
    let m = pp_error (G.error e) in
    check_no_secret what m;
    Printf.printf "%s: %s\n" what m
  in
  let refused ?description ?status ?endpoint error =
    O.Refused { error; description; uri = None; status; endpoint }
  in
  show "the user said no (a redirect)" (refused "access_denied");
  show "a redirect's error with a description"
    (refused ~description:"Some scope?" "invalid_scope");
  show "the token endpoint's refusal"
    (refused ~description:"Malformed auth code." ~status:400
       ~endpoint:"https://oauth2.googleapis.com/token" "invalid_grant");
  show "a refusal without a description"
    (refused ~status:401 ~endpoint:"https://oauth2.googleapis.com/token"
       "invalid_client");
  let failed ?(endpoint = G.token_endpoint) error =
    O.Failed { error; endpoint }
  in
  show "a network error" (failed (Transport "connection refused"));
  show "a network error, the device endpoint"
    (failed ~endpoint:G.device_authorization_endpoint (Transport "timed out"));
  (* openapi-oauth2 leaves the body out; one with tokens, should it not. *)
  show "a 200 that is not a token"
    (failed
       (Unexpected
          {
            status = 200;
            reason = "not an OAuth answer in JSON";
            body = {|{"access_token":"ya29.secret","expires_in":"soon"}|};
          }));
  show "a 502"
    (failed
       (Status
          {
            status = 502;
            kind = None;
            message = "Bad gateway";
            code = None;
            param = None;
            details = [];
            body = "1//refresh";
          }));
  show "a redirect"
    (failed
       (Redirected
          {
            status = 302;
            location = "https://example.test/login?token=ya29.secret";
            body = "";
          }));
  show "a rate limit"
    (failed
       (Rate_limited
          {
            error =
              Status
                {
                  status = 429;
                  kind = None;
                  message = "Too many requests";
                  code = Some "429";
                  param = None;
                  details = [];
                  body = "";
                };
            retry_after = None;
            reset = None;
            headers = [];
          }));
  show "a redirect without state" (O.Invalid "the redirect has no state");
  show "the listener's deadline"
    (O.Stopped "no redirect reached the listener within 300s")

let () =
  client_files ();
  url ();
  grants ();
  login_hints ();
  errors ()

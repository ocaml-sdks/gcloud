(* Google's OAuth 2.0 endpoints and checks for openapi-oauth2's web flow:
   the Desktop app client's file, the authorization URL's parameters, the
   grant from the exchanged token, the errors. Pure: no I/O. *)

module O = Openapi_oauth2
module C = Gcloud_auth.Consent

type error = Gcloud_auth.error

let authorization_endpoint = "https://accounts.google.com/o/oauth2/v2/auth"
let token_endpoint = Gcloud_auth.oauth_token_url
let device_authorization_endpoint = "https://oauth2.googleapis.com/device/code"
let revocation_endpoint = "https://oauth2.googleapis.com/revoke"

(* JSON, read leniently, so that errors name the member. *)

let mem name = function
  | Jsont.Object (m, _) ->
      List.find_map (fun ((n, _), v) -> if n = name then Some v else None) m
  | _ -> None

let str j name =
  match mem name j with Some (Jsont.String (s, _)) -> Some s | _ -> None

let str_nonempty j name = match str j name with Some "" -> None | v -> v

let parse_json s =
  match Jsont_bytesrw.decode_string' Jsont.json s with
  | Ok j -> Ok j
  | Error e -> Error (Openapi_runtime.json_error e)

(* Printable ASCII, at most [max] characters: text of others (an ID
   token's claims, a runner's message) in a message. *)
let sanitize ?(max = 200) s =
  let s = if String.length s > max then String.sub s 0 max ^ "..." else s in
  String.map (fun c -> if c >= ' ' && c <= '~' then c else '?') s

(* Clients *)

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

(* The project, which an [O.client] does not hold. *)
type client = { oauth : O.client; project_id : string option }

let oauth_client c = c.oauth
let client_id c = O.client_id c.oauth
let project_id c = c.project_id

(* [client_of_string] gives every client a secret. *)
let client_secret c = Option.value (O.client_secret c.oauth) ~default:""

(* The clock as openapi-oauth2 reads it: a time Ptime cannot represent
   (not one of a clock) is its nearest bound. *)
let ptime_clock now () =
  let t = now () in
  match Ptime.of_float_s t with
  | Some p -> p
  | None -> if t < 0. then Ptime.min else Ptime.max

let normal_universe u = String.lowercase_ascii (String.trim u)
let bad m = Error (Gcloud_auth.Invalid_credentials ("OAuth client file: " ^ m))

let client_of_string ?(trust_urls = false) ?universe_domain
    ?(getenv = Sys.getenv_opt) ?(now = Unix.gettimeofday) s =
  let default = Gcloud_auth.default_universe_domain in
  let expected =
    normal_universe
      (match universe_domain with
      | Some u -> u
      | None -> (
          match getenv "GOOGLE_CLOUD_UNIVERSE_DOMAIN" with
          | Some u when String.trim u <> "" -> u
          | _ -> default))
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
                   (Option.value (str_nonempty j "universe_domain") ~default))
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
          | Some _, Some _, Ok (), Ok () when universe <> default ->
              Error
                (Gcloud_auth.Unsupported
                   (Printf.sprintf
                      "user credentials in universe %s (only %s is supported)"
                      universe default))
          | Some client_id, Some client_secret, Ok (), Ok () ->
              Ok
                {
                  oauth =
                    O.client ~client_secret ~authorization_endpoint
                      ~device_authorization_endpoint ~revocation_endpoint
                      ~now:(ptime_clock now) ~token_endpoint client_id;
                  project_id = str_nonempty c "project_id";
                })
      | None, Some _ ->
          Error
            (Gcloud_auth.Unsupported
               "OAuth client file: a web application client (\"web\"); the \
                consent flow of installed applications needs a Desktop app \
                client (\"installed\")")
      | _ -> bad "no \"installed\" object (not a Desktop app client's file)")

(* The authorization URL *)

let params ?login_hint ?(prompt = []) () =
  ("access_type", "offline")
  :: (match login_hint with Some h -> [ ("login_hint", h) ] | None -> [])
  @ match prompt with [] -> [] | p -> [ ("prompt", String.concat " " p) ]

(* The grant *)

let google_issuers = [ "https://accounts.google.com"; "accounts.google.com" ]

(* The claims of the ID token of a token response, read but not
   verified: received from Google's token endpoint over TLS, in exchange
   for the code, the client's secret and the PKCE verifier, which OpenID
   Connect Core 1.0, 3.1.3.7, item 6 allows in place of checking the
   signature ("If the ID Token is received via direct communication
   between the Client and the Token Endpoint ..., the TLS server
   validation MAY be used to validate the issuer in place of checking the
   token signature"), as Google's OpenID Connect page says for this case.
   [Openapi_oauth2.Id_token] reads the claims and checks the issuer (one
   of Google's two), the audience (the client id, and [azp] when the
   token has one, as it must when there are several) and the expiry
   (items 2 to 5, 9). Anything else, or an
   empty [sub]: no identity. *)
let identity_of_id_token ~client_id ~now jwt =
  match O.Id_token.claims jwt with
  | Error _ -> None
  | Ok c -> (
      match O.Id_token.check ~issuers:google_issuers ~client_id ~now c with
      | Ok () when c.sub <> "" ->
          Some
            {
              C.sub = c.sub;
              email = (match c.email with Some "" -> None | e -> e);
              email_verified = c.email_verified = Some true;
              hosted_domain = str_nonempty c.json "hd";
            }
      | _ -> None)

let words s = List.filter (( <> ) "") (String.split_on_char ' ' s)

let grant client (t : O.token) =
  match t.refresh_token with
  | None ->
      Error
        (Gcloud_auth.Unreachable
           {
             url = token_endpoint;
             message =
               "no refresh_token in the response (the grant gives an access \
                token only; Google documents one for installed applications: \
                Gcloud_oauth.params ~prompt:[\"consent\"] asks the user again, \
                which gives one)";
           })
  | Some refresh_token ->
      Ok
        {
          C.user =
            {
              Gcloud_auth.File.client_id = client_id client;
              client_secret = client_secret client;
              refresh_token;
              quota_project_id = None;
              universe_domain = None;
            };
          token =
            {
              Gcloud_auth.token = t.access_token;
              expiry = Option.map Ptime.to_float_s t.expires_at;
            };
          granted_scopes = (match t.scope with Some s -> words s | None -> []);
          identity =
            Option.bind t.id_token
              (identity_of_id_token ~client_id:(client_id client)
                 ~now:(O.now client.oauth));
        }

let check_login_hint ~login_hint (g : C.grant) =
  let fail m = Error (Gcloud_auth.Invalid_credentials ("consent: " ^ m)) in
  match g.identity with
  | None ->
      fail
        "no usable ID token in the grant to check the account (ask for the \
         scopes openid and email)"
  | Some id when not (String.contains login_hint '@') ->
      if String.equal login_hint id.sub then Ok ()
      else fail "the account that consented is not login_hint's (its sub)"
  | Some { email = None; _ } ->
      fail
        "no email in the grant's ID token to check the account (ask for the \
         email scope)"
  | Some { email_verified = false; _ } ->
      fail "the email of the grant's ID token is not verified"
  | Some { email = Some e; _ } ->
      if String.lowercase_ascii login_hint = String.lowercase_ascii e then Ok ()
      else
        fail
          (Printf.sprintf "the account that consented (%s) is not login_hint's"
             (sanitize ~max:254 e))

(* Errors *)

(* A failed request: its status and what the runner says of it, not the
   response's body. *)
let rec failed ~url : Openapi_runner.error -> error = function
  | Transport message | Runtime message ->
      Unreachable { url; message = sanitize message }
  | Not_sent message ->
      Unreachable
        { url; message = sanitize (message ^ " (the request was not sent)") }
  | Unsendable message ->
      Unreachable
        { url; message = sanitize (message ^ " (the request cannot be sent)") }
  | (Page_cycle _ | Poll_timeout _ | Deadline _) as e ->
      Unreachable
        {
          url;
          message = sanitize (Format.asprintf "%a" Openapi_runner.pp_error e);
        }
  | Rate_limited { error; _ } -> failed ~url error
  | Unexpected { status; reason; _ } when status >= 200 && status < 300 ->
      Unreachable { url; message = sanitize reason }
  | Unexpected { status; reason; _ } ->
      Refused { url; status; error = None; message = sanitize reason }
  | Redirected { status; location; _ } ->
      Refused
        {
          url;
          status;
          error = None;
          message =
            "a redirect to " ^ sanitize (Gcloud_runtime.redact_url location);
        }
  | Status { status; message; code; _ } ->
      Refused
        {
          url;
          status;
          error = Option.map (sanitize ~max:64) code;
          message = sanitize message;
        }
  | Api { status; errors; _ } ->
      Refused
        {
          url;
          status;
          error = None;
          message =
            sanitize
              (String.concat "; "
                 (List.map
                    (fun (m : Openapi_runner.message) -> m.message)
                    errors));
        }

let error : O.error -> error = function
  | Refused { error; description; status; endpoint = None; _ } ->
      (* A redirect's: its text sanitized by openapi-oauth2. *)
      Refused
        {
          url = authorization_endpoint;
          status = Option.value status ~default:302;
          error = Some error;
          message =
            Option.value description
              ~default:"the authorization was not granted";
        }
  | Refused { error; description; status; endpoint = Some url; _ } ->
      Refused
        {
          url;
          status = Option.value status ~default:400;
          error = Some error;
          message = Option.value description ~default:"";
        }
  | Failed { error; endpoint } -> failed ~url:endpoint error
  | Invalid m -> Invalid_credentials ("consent: " ^ m)
  | Stopped m -> No_credentials ("consent: " ^ m)

(* Token requests through a runner's http *)

module Token_runner
    (Io : Gcloud_auth.IO)
    (Auth : Gcloud_auth.S with type 'a io = 'a Io.t) =
struct
  module Io = Io

  type client = Auth.http

  let is_user_agent (k, _) = String.lowercase_ascii k = "user-agent"

  let run (http : Auth.http) (op : 'a Openapi_runtime.op) :
      ('a, Openapi_runner.error) result Io.t =
    match Openapi_runtime.request_base_url ~default:None op with
    | None ->
        Io.return
          (Error
             (Openapi_runner.Runtime
                "Gcloud_oauth.Token_runner: an operation without a base URL"))
    | Some base_url -> (
        match
          Openapi_runner.to_http ~base_url ~auth:(Openapi_runner.Headers []) op
        with
        | exception Invalid_argument m ->
            Io.return (Error (Openapi_runner.Runtime m))
        | r ->
            (* The runner's User-Agent, not the one to_http computes. An
               operation that may not be sent again is sent again only
               when it was not sent. The runner's error, when no response
               came, is the operation's. *)
            let r =
              {
                r with
                headers = List.filter (fun h -> not (is_user_agent h)) r.headers;
              }
            in
            let idempotent = op.idempotent = Some true in
            Io.map
              (function
                | Error e -> Error e
                | Ok (raw : Gcloud_runtime.raw) ->
                    Openapi_runner.of_http ~headers:raw.headers op
                      ~status:raw.status raw.body)
              (http.send ~idempotent r))

  (* The client's [send] with these settings: the policy's attempts for
     every request, sent again or not as [send] says. *)
  let with_ ?timeout ?retry ?headers ?follow_redirects ?base_url
      (http : Auth.http) =
    let unsupported what =
      invalid_arg
        ("Gcloud_oauth.Token_runner.with_: " ^ what
       ^ " is not supported: token requests go to their operation's URL, \
          following redirects as the client does")
    in
    if base_url <> None then unsupported "base_url";
    if follow_redirects <> None then unsupported "follow_redirects";
    let replace hs =
      let given (k, _) =
        List.exists
          (fun (k', _) -> String.lowercase_ascii k = String.lowercase_ascii k')
          hs
      in
      fun own -> List.filter (fun h -> not (given h)) own @ hs
    in
    match (timeout, retry, headers) with
    | None, None, None -> http
    | _ ->
        let send ?timeout:t ?attempts ?idempotent ?allow_http
            (r : Openapi_runner.http_request) =
          let r =
            match headers with
            | Some hs -> { r with headers = replace hs r.headers }
            | None -> r
          in
          let attempts =
            match (attempts, retry) with
            | None, Some (p : Openapi_runner.Retry.t) -> Some (p.max_retries + 1)
            | _ -> attempts
          in
          let timeout = match t with Some _ -> t | None -> timeout in
          http.send ?timeout ?attempts ?idempotent ?allow_http r
        in
        { http with send }
end

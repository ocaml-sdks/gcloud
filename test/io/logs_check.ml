(* What reaches Logs at Debug while a runner performs requests with a
   bearer token: a recording reporter; a check that no message carries the
   token, the request body or the response body (as the transport's IO
   would log them). *)

let token = "ya29.LOGS-CHECK-TOKEN"
let request_marker = "REQUEST-BODY-MARKER"
let response_marker = "RESPONSE-BODY-MARKER"

let response_json =
  Printf.sprintf {|{"name":"projects/p/topics/t","labels":{"k":"%s"}}|}
    response_marker

let handler (_ : Fake_api.request) = Fake_api.json response_json

(* What a request with the token and the bodies must not show, and the
   names that the reports give them. *)
let secrets =
  [
    ("access token", token);
    ("Authorization header", "uthorization");
    ("request body", request_marker);
    ("response body", response_marker);
  ]

(* A GET, and a POST with a body. *)
let get = Gcloud_pubsub_v1.Projects.Topics.get ~topic:"projects/p/topics/t" ()

let post =
  Gcloud_pubsub_v1.Projects.Topics.patch ~name:"projects/p/topics/t"
    ~body:
      (Gcloud_pubsub_v1.Update_topic_request.make
         ~topic:
           (Gcloud_pubsub_v1.Topic.make ~name:"projects/p/topics/t"
              ~labels:(Gcloud_runtime.String_map.singleton "k" request_marker)
              ())
         ~update_mask:[ "labels" ] ())
    ()

(* Counts only, nothing kept but the source names (at most 20): bounded
   whatever the runner logs. *)
let total = ref 0
let sources = ref []
let default_markers = [| token; request_marker; response_marker |]
let markers_ref = ref default_markers
let hits = ref [| 0; 0; 0 |]

let contains s sub =
  let n = String.length sub in
  let rec go i =
    i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
  in
  go 0

(* The runners' own log events (~log), formatted as Log.pp prints them. *)
let events = ref 0

(* The events in short (the last 20), for the provider's 401. *)
let kinds = ref []

let kind : Openapi_runner.Log.event -> string = function
  | Request { meth; attempt; _ } -> Printf.sprintf "request %s #%d" meth attempt
  | Response { attempt; status; _ } ->
      Printf.sprintf "response #%d %d" attempt status
  | Retry { attempt; delay; _ } ->
      Printf.sprintf "retry after #%d in %gs" attempt delay
  | Failure { attempt; _ } -> Printf.sprintf "failure #%d" attempt
  | Redirect { attempt; status; _ } ->
      Printf.sprintf "redirect #%d %d" attempt status

let event e =
  incr events;
  if List.length !kinds < 20 then kinds := kind e :: !kinds;
  let s = Format.asprintf "%a" Openapi_runner.Log.pp e in
  Array.iteri
    (fun i m -> if contains s m then !hits.(i) <- !hits.(i) + 1)
    !markers_ref

let record ?(markers = default_markers) () =
  events := 0;
  kinds := [];
  total := 0;
  sources := [];
  hits := Array.make (Array.length markers) 0;
  markers_ref := markers;
  Logs.set_level (Some Logs.Debug);
  Logs.set_reporter
    {
      Logs.report =
        (fun src _level ~over k msgf ->
          msgf (fun ?header:_ ?tags:_ fmt ->
              Format.kasprintf
                (fun s ->
                  incr total;
                  let name = Logs.Src.name src in
                  if (not (List.mem name !sources)) && List.length !sources < 20
                  then sources := name :: !sources;
                  Array.iteri
                    (fun i m -> if contains s m then !hits.(i) <- !hits.(i) + 1)
                    !markers_ref;
                  over ();
                  k ())
                fmt));
    }

let report ?(labels = [ "bearer token"; "request body"; "response body" ]) name
    =
  Logs.set_reporter Logs.nop_reporter;
  Logs.set_level None;
  (* Not "bos": conduit's TLS, when the switch has it, finds the system's
     certificates through it, and the output would depend on what is
     installed. Its messages are checked for the markers like the others. *)
  let sources = List.sort compare (List.filter (( <> ) "bos") !sources) in
  Printf.printf "%s: messages from %s%s\n" name
    (if sources = [] then "no source" else String.concat ", " sources)
    (if !events = 0 then ""
     else Printf.sprintf "; %d events of the runner's log" !events);
  List.iteri
    (fun i what ->
      match !hits.(i) with
      | 0 -> Printf.printf "  %s: in no message\n" what
      | n -> Printf.printf "  %s: in %d messages\n" what n)
    labels

(* The consent flow's secrets: the authorization code, the PKCE verifier,
   the client secret, the refresh token, the access tokens. *)
let consent_code = "4/0ALOGS-CHECK-CODE"
let consent_secret = "GOCSPX-LOGS-CHECK-SECRET"
let consent_refresh = "1//LOGS-CHECK-REFRESH"
let consent_first = "ya29.LOGS-CHECK-FIRST"
let consent_refreshed = "ya29.LOGS-CHECK-REFRESHED"

let consent_handler (r : Fake_api.request) =
  let has sub = contains r.body sub in
  if has "grant_type=authorization_code" then
    Fake_api.json
      (Printf.sprintf
         {|{"access_token":"%s","expires_in":3600,"refresh_token":"%s","scope":"openid","token_type":"Bearer"}|}
         consent_first consent_refresh)
  else if has "grant_type=refresh_token" then
    Fake_api.json
      (Printf.sprintf
         {|{"access_token":"%s","expires_in":3600,"token_type":"Bearer"}|}
         consent_refreshed)
  else handler r

(* State bytes, then verifier bytes: fixed, so that the verifier is known. *)
let consent_random () =
  let n = ref 0 in
  fun k ->
    incr n;
    String.make k (if !n = 1 then 'A' else 'B')

let consent_verifier =
  Openapi_oauth2.Pkce.verifier ~random:(fun k -> String.make k 'B')

let consent_client =
  match
    Gcloud_oauth.client_of_string
      ~getenv:(fun _ -> None)
      (Printf.sprintf {|{"installed":{"client_id":"cid","client_secret":"%s"}}|}
         consent_secret)
  with
  | Ok c -> c
  | Error _ -> failwith "the client file"

let consent_session () =
  Openapi_oauth2.start ~random:(consent_random ())
    ~redirect_uri:"http://127.0.0.1:5555/" ~scope:[ "openid" ]
    ~params:(Gcloud_oauth.params ())
    (Gcloud_oauth.oauth_client consent_client)

let consent_code_of s =
  let state = Openapi_oauth2.Jwt.base64url (String.make 32 'A') in
  match
    Openapi_oauth2.redirect s
      (Printf.sprintf "state=%s&code=%s" state consent_code)
  with
  | Some (Ok c) -> c
  | _ -> failwith "not a redirect"

(* The exchanged token as a grant (Gcloud_oauth.grant). *)
let consent_grant = function
  | Error e -> Error (Gcloud_oauth.error e)
  | Ok t -> Gcloud_oauth.grant consent_client t

let consent_markers =
  [|
    consent_code;
    consent_verifier;
    consent_secret;
    consent_refresh;
    consent_first;
    consent_refreshed;
  |]

let consent_labels =
  [
    "authorization code";
    "PKCE verifier";
    "client secret";
    "refresh token";
    "first access token";
    "refreshed access token";
  ]

(* Google's token endpoint, sent to the fake instead. *)
let rewrite ~base url =
  let google = "https://oauth2.googleapis.com" in
  if String.starts_with ~prefix:google url then
    base
    ^ String.sub url (String.length google)
        (String.length url - String.length google)
  else url

(* What the fake received: methods, paths, grant types. *)
let print_requests server =
  List.iter
    (fun (r : Fake_api.request) ->
      let grant =
        List.find_opt
          (fun f -> String.starts_with ~prefix:"grant_type=" f)
          (String.split_on_char '&' r.body)
      in
      Printf.printf "  request: %s %s%s\n" r.meth
        (List.hd (String.split_on_char '?' r.target))
        (match grant with Some g -> " " ^ g | None -> ""))
    (Fake_api.requests server)

(* A client with a credentials provider (Auth.credentials_provider): its first token
   refused with 401, renewed, the request sent again. *)
let provider_first = "ya29.LOGS-PROVIDER-FIRST"
let provider_renewed = "ya29.LOGS-PROVIDER-RENEWED"

let provider_markers =
  [| provider_first; provider_renewed; request_marker; response_marker |]

let provider_labels =
  [ "first token"; "renewed token"; "request body"; "response body" ]

let provider_handler (r : Fake_api.request) =
  if List.assoc_opt "authorization" r.headers = Some ("Bearer " ^ provider_first)
  then
    Fake_api.json ~status:401
      {|{"error":{"code":401,"message":"expired","status":"UNAUTHENTICATED"}}|}
  else handler r

(* Tokens for Auth.credentials: the first, then the renewed one. *)
let provider_token () =
  let n = ref 0 in
  fun () ->
    incr n;
    Ok
      {
        Gcloud_auth.token =
          (if !n = 1 then provider_first else provider_renewed);
        expiry = None;
      }

(* The requests, by method, path and token, and the runner's events. *)
let print_provider_requests server =
  Printf.printf "  events: %s\n" (String.concat ", " (List.rev !kinds));
  List.iter
    (fun (r : Fake_api.request) ->
      Printf.printf "  request: %s %s with the %s\n" r.meth
        (List.hd (String.split_on_char '?' r.target))
        (match List.assoc_opt "authorization" r.headers with
        | Some a when a = "Bearer " ^ provider_first -> "first token"
        | Some a when a = "Bearer " ^ provider_renewed -> "renewed token"
        | Some _ -> "another token"
        | None -> "no token"))
    (Fake_api.requests server)

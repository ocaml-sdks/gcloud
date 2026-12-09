(* Gcloud_runtime without network: errors as the runners report them,
   credentials, and the URLs of generated operations. *)

module S = Gcloud_storage_v1
module P = Gcloud_pubsub_v1

(* An error response, through the runners' decoding (Openapi_runtime) and
   Gcloud_runtime's. *)
let error ~status body =
  let op = S.Buckets.get ~bucket:"b" () in
  match Openapi_runner.of_http op ~status body with
  | Ok _ -> print_endline "ok?!"
  | Error e -> (
      match Gcloud_runtime.of_runner_error e with
      | Gcloud_runtime.Api a as e ->
          Format.printf "%a@.  status %s, %d details, %d errors@."
            Gcloud_runtime.pp_error e
            (Option.value ~default:"-" a.status)
            (List.length a.details) (List.length a.errors)
      | e -> Format.printf "%a@." Gcloud_runtime.pp_error e)

(* As the runners send it, with Gcloud_runtime.Api's settings. *)
let request ?base_url ?(auth = Gcloud_runtime.Anonymous) ?user_agent op =
  let base_url =
    Option.get
      (Openapi_runtime.request_base_url ?override:base_url
         ~default:Gcloud_runtime.Api.base_url op)
  in
  let r =
    Openapi_runner.to_http ~base_url ~agent:Gcloud_runtime.Api.user_agent
      ?user_agent
      ~auth:(Gcloud_runtime.runner_auth auth)
      (Gcloud_runtime.authorize auth op)
  in
  Printf.printf "%s %s\n" r.meth r.url;
  List.iter
    (fun (k, v) ->
      (* Versions vary. *)
      let ua = Gcloud_runtime.user_agent in
      let v =
        if k = "User-Agent" && String.ends_with ~suffix:ua v then
          String.sub v 0 (String.length v - String.length ua) ^ "GCLOUD"
        else v
      in
      Printf.printf "  %s: %s\n" k v)
    r.headers

let () =
  print_endline "== errors";
  (* Storage, missing bucket (older form). *)
  error ~status:404
    {|{"error":{"code":404,"message":"The specified bucket does not exist.","errors":[{"message":"The specified bucket does not exist.","domain":"global","reason":"notFound"}]}}|};
  (* Discovery, invalid API key (google.rpc.Status, with details). *)
  error ~status:400
    {|{"error":{"code":400,"message":"API key not valid. Please pass a valid API key.","status":"INVALID_ARGUMENT","details":[{"@type":"type.googleapis.com/google.rpc.ErrorInfo","reason":"API_KEY_INVALID","domain":"googleapis.com","metadata":{"service":"discovery.googleapis.com"}},{"@type":"type.googleapis.com/google.rpc.LocalizedMessage","locale":"en-US","message":"API key not valid. Please pass a valid API key."}]}}|};
  (* Without code: the HTTP status. *)
  error ~status:503 {|{"error":{"message":"Service unavailable"}}|};
  (* Not Google's form. *)
  error ~status:404 "<html><body>Not Found</body></html>";
  (* A server stream's error (Firestore's runQuery, live): the
     error object in an array. *)
  error ~status:409
    {|[{"error":{"code":409,"message":"Transaction is aborted.","status":"ABORTED"}}
]|};
  error ~status:400 {|[]|};
  (* An error ending a stream answered 200 (Gcloud_runtime.stream, the
     generated streaming operations' codec). *)
  let stream body =
    let op = S.Buckets.get ~bucket:"b" () in
    let op =
      {
        op with
        Gcloud_runtime.response =
          Gcloud_runtime.Json (Gcloud_runtime.stream Jsont.json);
      }
    in
    match Openapi_runner.of_http op ~status:200 body with
    | Ok l -> Printf.printf "stream: %d elements\n" (List.length l)
    | Error e ->
        Format.printf "stream: %a@." Gcloud_runtime.pp_error
          (Gcloud_runtime.of_runner_error e)
  in
  stream {|[{"a":1},{"b":2}]|};
  stream
    {|[{"a":1},{"error":{"code":409,"message":"Aborted mid-stream.","status":"ABORTED"}}]|};
  stream {|[{"a":1},{"error":{"code":409,"message":"m","errors":[1]}}]|};
  (* openapi-gen's page cycle: Gcloud_runtime's. *)
  let cycle ?cursor query =
    match
      Gcloud_runtime.of_runner_error
        (Openapi_runner.Page_cycle { path = "/storage/v1/b"; query; cursor })
    with
    | Gcloud_runtime.Page_cycle _ as e ->
        Format.printf "page cycle: %a@." Gcloud_runtime.pp_error e
    | e ->
        Format.printf "page cycle, not Page_cycle: %a@." Gcloud_runtime.pp_error
          e
  in
  cycle ~cursor:("pageToken", "A") [ ("project", "p"); ("pageToken", "A") ];
  cycle [ ("page", "2") ];
  cycle ~cursor:("page", "2") [ ("page", "2") ];
  (* openapi-gen's poll timeout: an operation's. *)
  (match
     Gcloud_runtime.of_runner_error
       (Openapi_runner.Poll_timeout
          { path = "/v2/projects/p/locations/l/operations/op1"; waited = 2.5 })
   with
  | Gcloud_runtime.Operation_timeout _ as e ->
      Format.printf "poll timeout: %a@." Gcloud_runtime.pp_error e
  | e ->
      Format.printf "poll timeout, not Operation_timeout: %a@."
        Gcloud_runtime.pp_error e);
  print_endline "== requests";
  request
    (S.Objects.get ~bucket:"gcp-public-data-landsat"
       ~object_:"LC08/01/index.csv" ());
  request ~base_url:"http://localhost:4443"
    (S.Buckets.list ~project:"p" ~max_results:2 ());
  request ~auth:(Gcloud_runtime.Bearer "ya29.token") ~user_agent:"my-app/1.0"
    (P.Projects.Topics.get ~topic:"projects/p/topics/t" ());
  request ~auth:(Gcloud_runtime.Api_key "AIza")
    (P.Projects.Topics.list ~project:"projects/p" ~page_size:10 ())

(* Typed details, as live (dev/notes/phase3.md) and from
   google/rpc/error_details.proto. *)
let details body =
  match Gcloud_runtime.decode_json Gcloud_runtime.api_error_jsont body with
  | Error e -> print_endline e
  | Ok e ->
      let module D = Gcloud_runtime.Details in
      List.iter
        (function
          | D.Error_info i ->
              Printf.printf "  ErrorInfo %s %s [%s]\n" i.reason i.domain
                (String.concat "; "
                   (List.map (fun (k, v) -> k ^ "=" ^ v) i.metadata))
          | Retry_info d -> Printf.printf "  RetryInfo %gs\n" d
          | Quota_failure l ->
              List.iter
                (fun (v : D.quota_violation) ->
                  Printf.printf "  QuotaFailure %s %s %s %s\n" v.subject
                    v.quota_metric v.quota_id
                    (Option.fold ~none:"-" ~some:Int64.to_string v.quota_value))
                l
          | Bad_request l ->
              List.iter
                (fun (v : D.field_violation) ->
                  Printf.printf "  BadRequest %s: %s%s\n" v.field v.description
                    (match v.localized_message with
                    | Some m -> " (" ^ m.locale ^ ": " ^ m.message ^ ")"
                    | None -> ""))
                l
          | Precondition_failure l ->
              List.iter
                (fun (v : D.precondition_violation) ->
                  Printf.printf "  PreconditionFailure %s %s\n" v.type_
                    v.subject)
                l
          | Help l ->
              List.iter
                (fun (l : D.link) ->
                  Printf.printf "  Help %s %s\n" l.description l.url)
                l
          | Localized_message m ->
              Printf.printf "  LocalizedMessage %s %s\n" m.locale m.message
          | Resource_info r ->
              Printf.printf "  ResourceInfo %s %s\n" r.resource_type
                r.resource_name
          | Request_info r -> Printf.printf "  RequestInfo %s\n" r.request_id
          | Debug_info d ->
              Printf.printf "  DebugInfo %d %s\n"
                (List.length d.stack_entries)
                d.detail
          | Other _ -> print_endline "  other")
        (D.of_error e);
      Printf.printf "  retry_delay %s, error_info %s, %d field violations\n"
        (Option.fold ~none:"-" ~some:string_of_float (D.retry_delay e))
        (Option.fold ~none:"-"
           ~some:(fun (i : D.error_info) -> i.reason)
           (D.error_info e))
        (List.length (D.bad_request e))

let () =
  print_endline "== details";
  details
    {|{"error":{"code":400,"message":"m","status":"INVALID_ARGUMENT","details":[
      {"@type":"type.googleapis.com/google.rpc.BadRequest","fieldViolations":[{"field":"secret.ttl","description":"Invalid value","localizedMessage":{"locale":"en","message":"invalide"}}]},
      {"@type":"type.googleapis.com/google.rpc.ErrorInfo","reason":"SERVICE_DISABLED","domain":"googleapis.com","metadata":{"service":"x.googleapis.com"}},
      {"@type":"type.googleapis.com/google.rpc.RetryInfo","retryDelay":"1.500s"},
      {"@type":"type.googleapis.com/google.rpc.QuotaFailure","violations":[{"subject":"project:p","quotaMetric":"m","quotaId":"q","quotaValue":"100"}]},
      {"@type":"type.googleapis.com/google.rpc.PreconditionFailure","violations":[{"type":"googleapis.com","subject":"?error_code=220002"}]},
      {"@type":"type.googleapis.com/google.rpc.Help","links":[{"description":"console","url":"https://console.cloud.google.com"}]},
      {"@type":"type.googleapis.com/google.rpc.LocalizedMessage","locale":"en-US","message":"lm"},
      {"@type":"type.googleapis.com/google.rpc.ResourceInfo","resourceType":"topic","resourceName":"t"},
      {"@type":"type.googleapis.com/google.rpc.RequestInfo","requestId":"r1"},
      {"@type":"type.googleapis.com/google.rpc.DebugInfo","stackEntries":["a","b"],"detail":"d"},
      {"@type":"type.googleapis.com/google.example.Unknown"}]}}|};
  print_endline "== google.rpc.Status of operations";
  List.iter
    (fun code ->
      let e =
        Gcloud_runtime.of_status
          (match
             Gcloud_runtime.decode_json Jsont.json
               (Printf.sprintf {|{"code":%d,"message":"m"}|} code)
           with
          | Ok j -> j
          | Error e -> failwith e)
      in
      Printf.printf "  %d: %d %s\n" code e.code (Option.get e.status))
    [ 1; 3; 5; 6; 7; 8; 9; 14; 16; 99 ];
  print_endline "== idempotent methods";
  let module Retry = Openapi_runner.Retry in
  let rules = Gcloud_runtime.retry_rules in
  let verdict status = Gcloud_runtime.classify ~now:0. ~status ~headers:[] "" in
  (* Whether the first attempt's failure with this status is retried. *)
  let retried ~idempotent status =
    Retry.decide Retry.default rules ~idempotent ~attempt:1 (verdict status)
    <> None
  in
  List.iter
    (fun (what, op) ->
      let idempotent ?idempotent () =
        snd
          (Retry.prepare ~rules ?idempotent op
             (Openapi_runner.to_http ~base_url:"https://x" ~auth:(Headers []) op))
      in
      let i = idempotent () in
      Printf.printf
        "  %s: idempotent %b; 503 retried %b, 429 %b, 409 %b; forced: %b\n" what
        i
        (retried ~idempotent:i 503)
        (retried ~idempotent:i 429)
        (retried ~idempotent:i 409)
        (idempotent ~idempotent:true ()))
    [
      ("GET", Gcloud_runtime.make ~meth:`GET ~path:"/" ~response:Empty ());
      ("PUT", Gcloud_runtime.make ~meth:`PUT ~path:"/" ~response:Empty ());
      ("DELETE", Gcloud_runtime.make ~meth:`DELETE ~path:"/" ~response:Empty ());
      ("POST", Gcloud_runtime.make ~meth:`POST ~path:"/" ~response:Empty ());
      ("PATCH", Gcloud_runtime.make ~meth:`PATCH ~path:"/" ~response:Empty ());
    ];
  print_endline "== RetryInfo as the delay (Gcloud_runtime.classify)";
  let body status =
    Printf.sprintf
      {|{"error":{"code":%d,"details":[{"@type":"type.googleapis.com/google.rpc.RetryInfo","retryDelay":"2s"}]}}|}
      status
  in
  List.iter
    (fun (status, headers) ->
      Printf.printf "  %d%s: %s\n" status
        (if headers = [] then "" else " with Retry-After")
        (match
           Gcloud_runtime.classify ~now:0. ~status ~headers (body status)
         with
        | Fail -> "not retried"
        | Retry { delay; _ } ->
            "retried after "
            ^ Option.fold ~none:"backoff" ~some:string_of_float delay
        | Rate_limit { delay; _ } ->
            "rate limit, after "
            ^ Option.fold ~none:"backoff" ~some:string_of_float delay))
    [
      (429, []); (503, []); (503, [ ("retry-after", "5") ]); (409, []); (400, []);
    ];
  (* A 403 is PERMISSION_DENIED but for Google's rate limits in the older
     form: upstream's GitHub signs (Retry-After, x-ratelimit-remaining: 0,
     "abuse detection") do not make it one. *)
  print_endline "== 403 (Gcloud_runtime.classify)";
  let denied =
    {|{"error":{"code":403,"message":"Permission 'pubsub.topics.get' denied on resource (or it may not exist).","status":"PERMISSION_DENIED","details":[{"@type":"type.googleapis.com/google.rpc.ErrorInfo","reason":"IAM_PERMISSION_DENIED","domain":"iam.googleapis.com"}]}}|}
  and older reason =
    Printf.sprintf
      {|{"error":{"code":403,"message":"m","errors":[{"domain":"usageLimits","reason":"%s","message":"m"}]}}|}
      reason
  in
  List.iter
    (fun (what, headers, body) ->
      Printf.printf "  %s: %s\n" what
        (match Gcloud_runtime.classify ~now:0. ~status:403 ~headers body with
        | Fail -> "not retried"
        | Retry _ -> "retried"
        | Rate_limit { delay; _ } ->
            "rate limit, after "
            ^ Option.fold ~none:"backoff" ~some:string_of_float delay))
    [
      ("PERMISSION_DENIED", [], denied);
      ("PERMISSION_DENIED, Retry-After", [ ("retry-after", "1") ], denied);
      ( "PERMISSION_DENIED, x-ratelimit-remaining: 0",
        [ ("x-ratelimit-remaining", "0"); ("x-ratelimit-reset", "5") ],
        denied );
      ( "PERMISSION_DENIED, \"abuse detection\" in its message",
        [],
        {|{"error":{"code":403,"message":"Blocked by abuse detection","status":"PERMISSION_DENIED"}}|}
      );
      ("no body", [], "");
      ("not JSON", [ ("retry-after", "1") ], "<html>Forbidden</html>");
      ("forbidden", [], older "forbidden");
      ("rateLimitExceeded", [], older "rateLimitExceeded");
      ( "rateLimitExceeded, Retry-After",
        [ ("retry-after", "3") ],
        older "rateLimitExceeded" );
      ("userRateLimitExceeded", [], older "userRateLimitExceeded");
      ("apiLimitExceeded", [], older "apiLimitExceeded");
      ("quotaExceeded", [], older "quotaExceeded");
      ("dailyLimitExceeded", [], older "dailyLimitExceeded");
      ( "rateLimitExceeded, second item",
        [],
        {|{"error":{"code":403,"message":"m","errors":[{"reason":"forbidden"},{"reason":"rateLimitExceeded"}]}}|}
      );
      ( "rateLimitExceeded and RetryInfo",
        [],
        {|{"error":{"code":403,"message":"m","errors":[{"reason":"rateLimitExceeded"}],"details":[{"@type":"type.googleapis.com/google.rpc.RetryInfo","retryDelay":"2s"}]}}|}
      );
    ]

(* Time types (PLAN 6.7): round trips, precision, malformed values; in
   bodies and query parameters. *)
let () =
  print_endline "== durations";
  List.iter
    (fun s ->
      match Gcloud_runtime.duration_of_string s with
      | Ok d ->
          let days, ps = Ptime.Span.to_d_ps d in
          Printf.printf "  %s -> %s (%d d, %Ld ps)\n" s
            (Gcloud_runtime.duration_to_string d)
            days ps
      | Error e -> Printf.printf "  %s -> error: %s\n" s e)
    [
      "3.5s";
      "0s";
      "-0.5s";
      "1.000000001s";
      "-1.000001s";
      "315576000000s";
      "315576000000.000000001s";
      "86400.25s";
      "1.0000000001s";
      "3.s";
      ".5s";
      "3.5";
      "+3s";
      "1e3s";
      "";
    ];
  let span = Ptime.Span.of_float_s 1.2345678912 |> Option.get in
  Printf.printf "  finer than a nanosecond: %s\n"
    (Gcloud_runtime.duration_to_string span);
  print_endline "== field masks";
  List.iter
    (fun s ->
      match Gcloud_runtime.field_mask_of_string s with
      | Ok l ->
          Printf.printf "  %S -> [%s] -> %S\n" s (String.concat "; " l)
            (Gcloud_runtime.field_mask_to_string l)
      | Error e -> Printf.printf "  %S -> error: %s\n" s e)
    [ "name,labels.env"; "description"; ""; "a,,b"; "a, b"; "a," ];
  print_endline "== timestamps";
  List.iter
    (fun s ->
      match Gcloud_runtime.timestamp_of_string s with
      | Ok t ->
          Printf.printf "  %s -> %s\n" s (Gcloud_runtime.timestamp_to_string t)
      | Error e -> Printf.printf "  %s -> error: %s\n" s e)
    [
      "2026-12-02T10:15:40.120Z";
      "2026-12-02T10:15:40.123456789+01:00";
      "2026-12-02T10:15:40.1234567891Z";
      "2026-12-02";
      "02/12/2026";
    ];
  print_endline "== in a body (Pub/Sub's subscription), read back";
  let module Ps = Gcloud_pubsub_v1 in
  let body =
    {|{"name":"projects/p/subscriptions/s","topic":"projects/p/topics/t","messageRetentionDuration":"604800s","expirationPolicy":{"ttl":"2678400.5s"},"bigqueryConfig":{"table":"p.d.t"}}|}
  in
  (match Gcloud_runtime.decode_json Ps.Subscription.jsont body with
  | Ok s ->
      Printf.printf "  retention %s, ttl %s\n  %s\n"
        (Option.fold ~none:"-" ~some:Gcloud_runtime.duration_to_string
           s.message_retention_duration)
        (Option.fold ~none:"-" ~some:Gcloud_runtime.duration_to_string
           (Option.bind s.expiration_policy (fun p -> p.ttl)))
        (Result.get_ok (Jsont_bytesrw.encode_string Ps.Subscription.jsont s))
  | Error e -> print_endline e);
  (match
     Gcloud_runtime.decode_json Ps.Subscription.jsont
       {|{"messageRetentionDuration":"a week"}|}
   with
  | Ok _ -> print_endline "  a malformed duration: decoded?!"
  | Error e -> Printf.printf "  a malformed duration: %s\n" e);
  print_endline "== in query parameters";
  let module Run = Gcloud_run_v2 in
  request
    (Run.Projects.Locations.Services.patch
       ~name:"projects/p/locations/l/services/s"
       ~update_mask:[ "description"; "template.scaling" ]
       ~body:(Run.Service.make ()) ())

(* The URL polled for a Compute-style operation: its selfLink's path on the
   poller's base URL, whatever the selfLink says (a selfLink without :// must
   not change the host). *)
let () =
  print_endline "== Compute-style operations: the URL polled";
  let poller =
    Gcloud_runtime.Operation.self_link
      ~base_url:"https://compute.googleapis.com/" ~wait:false ()
  in
  List.iter
    (fun link ->
      let json =
        Printf.sprintf {|{"name":"op","status":"RUNNING","selfLink":%S}|} link
      in
      match
        Gcloud_runtime.decode_json
          (Gcloud_runtime.Operation.jsont poller Jsont.json)
          json
      with
      | Error e -> print_endline e
      | Ok op -> (
          match Gcloud_runtime.Operation.get op with
          | get ->
              let r =
                Openapi_runner.to_http ~base_url:(Option.get get.base_url)
                  ~auth:(Openapi_runner.Headers []) get
              in
              Printf.printf "  %s -> %s\n" link r.url
          | exception Invalid_argument m -> Printf.printf "  %s -> %s\n" link m))
    [
      "https://www.googleapis.com/compute/v1/projects/p/zones/z/operations/op";
      "https://evil.example/compute/v1/projects/p/zones/z/operations/op";
      ".evil.example/compute/v1/projects/p/zones/z/operations/op";
      "@evil.example/compute/v1/projects/p/zones/z/operations/op";
      "/compute/v1/projects/p/zones/z/operations/op";
    ]

let () =
  print_endline "== URLs (Gcloud_runtime.parse_url)";
  List.iter
    (fun u ->
      Printf.printf "  %s -> %s\n" u
        (match Gcloud_runtime.parse_url u with
        | Some p ->
            Printf.sprintf "%s %s%s"
              (Gcloud_runtime.url_origin p)
              p.target
              (if Gcloud_runtime.is_loopback p.host then " (loopback)" else "")
        | None -> "-"))
    [
      "https://oauth2.googleapis.com/token";
      "HTTPS://Example.COM";
      "http://127.0.0.1:8080/a/?q=https://x/#frag";
      "http://[::1]:9/x";
      "http://localhost?x=1";
      "https://a@evil.example/";
      "https://good.example@evil.example/";
      "https://host:99999/";
      "https://host:8x/";
      "ftp://host/";
      "/relative";
      "https:///nohost";
      "http://127.0.0.1.evil.example/";
    ]

let () =
  print_endline "== URLs redacted (Gcloud_runtime.redact_url)";
  List.iter
    (fun u -> Printf.printf "  %s\n" (Gcloud_runtime.redact_url u))
    [
      "https://pubsub.googleapis.com/v1/projects/p/topics?key=AIzaSECRET&pageSize=3";
      "https://storage.googleapis.com/upload/storage/v1/b/b/o?uploadType=resumable&upload_id=SECRET";
      "https://www.googleapis.com/discovery/v1/apis?oauth_token=ya29.SECRET&access_token=ya29.SECRET";
      "https://storage.googleapis.com/b/o?X-Goog-Signature=SECRET&X-Goog-Credential=SECRET&X-Goog-Date=20261202T000000Z";
      "https://storage.googleapis.com/b/o?GoogleAccessId=sa%40p.iam.gserviceaccount.com&Expires=1&Signature=SECRET";
      "https://example.com/no-query";
    ];
  List.iter
    (Format.printf "  %a@." Gcloud_runtime.pp_auth_error)
    [
      Refused
        {
          url = "https://idp.example/token?key=SECRET";
          status = 403;
          error = None;
          message = "denied";
        };
      Unreachable
        { url = "http://127.0.0.1:9/t?access_token=SECRET"; message = "down" };
    ]

let () =
  print_endline "== {+name} (Gcloud_runtime.path_reserved, openapi-runtime's)";
  List.iter
    (fun s -> Printf.printf "  %S -> %s\n" s (Gcloud_runtime.path_reserved s))
    [
      "projects/p/topics/t";
      "projects/p/topics/r+s~t%41";
      "projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com";
      "a b?c#d[e]f";
      "x!$&'()*,;=:y";
      "caf\xc3\xa9";
    ]

(* Endpoint.resolve: a client's location and APIs without regional
   endpoints (global), a resource name's location without one (refused). *)
let () =
  print_endline "== Endpoint.resolve";
  let where ?location what op =
    Printf.printf "  %s: %s\n" what
      (match Gcloud_runtime.Endpoint.resolve ?location op with
      | op -> Option.value ~default:"-" op.Gcloud_runtime.base_url
      | exception Invalid_argument m ->
          (* Without the list of locations, which spec updates change. *)
          let m =
            match Str.search_forward (Str.regexp_string " (it has") m 0 with
            | i -> String.sub m 0 i
            | exception Not_found -> m
          in
          "Invalid_argument: " ^ m)
  in
  let publish =
    Gcloud_pubsub_v1.Projects.Topics.publish ~topic:"projects/p/topics/t"
      ~body:(Gcloud_pubsub_v1.Publish_request.make ())
      ()
  in
  where ~location:"europe-west1" "Pub/Sub, client in europe-west1" publish;
  where ~location:"mars-1" "Pub/Sub, client in mars-1" publish;
  where ~location:"europe-west1"
    "IAM Credentials (no regional endpoint), client in europe-west1"
    (Gcloud_iamcredentials_v1.Projects.Service_accounts.sign_blob
       ~name:"projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com"
       ~body:(Gcloud_iamcredentials_v1.Sign_blob_request.make ~payload:"x" ())
       ());
  let secret name =
    Gcloud_secretmanager_v1.Projects.Locations.Secrets.get ~name ()
  in
  where "Secret Manager, a regional secret in europe-west1"
    (secret "projects/p/locations/europe-west1/secrets/s");
  where ~location:"us-east1"
    "Secret Manager, a global secret, client in us-east1"
    (secret "projects/p/secrets/s");
  where "Secret Manager, a secret in mars-1 (no endpoint listed)"
    (secret "projects/p/locations/mars-1/secrets/s");
  (* A region's name the document does not list: Secret Manager lists no
     locational endpoint, so it is refused. *)
  where "Secret Manager, a secret in mars-north1 (no endpoint listed)"
    (secret "projects/p/locations/mars-north1/secrets/s");
  (* Cloud Run lists regional and locational endpoints: a client's
     location goes to the regional one. *)
  where ~location:"europe-west1" "Cloud Run, client in europe-west1"
    (Gcloud_run_v2.Projects.Locations.Services.get
       ~name:"projects/p/locations/europe-west1/services/s" ());
  (* Vertex AI as gcloud-gen describes it (by name; regional endpoints for
     its multi-regions only, locational ones for its regions, and the
     -preprod hosts it also lists): the location in the path decides,
     whatever the client's (dev/notes/services-vertexai.md). *)
  let module G = Gcloud_runtime in
  let e location url kind = { G.Endpoint.location; url; kind } in
  let root = "https://aiplatform.googleapis.com/" in
  ignore
    (G.Endpoint.api ~root_url:root ~by_name:true
       [
         e "europe-west1" "https://europe-west1-aiplatform.googleapis.com/"
           Locational;
         e "eu" "https://eu-aiplatform.googleapis.com/" Locational;
         e "eu" "https://aiplatform-preprod.eu.rep.googleapis.com/" Regional;
         e "eu" "https://aiplatform.eu.rep.googleapis.com/" Regional;
         e "us" "https://aiplatform.us.rep.googleapis.com/" Regional;
       ]);
  let generate l =
    G.make ~meth:`POST ~base_url:root
      ~path:
        (Printf.sprintf
           "/v1/projects/p/locations/%s/publishers/google/models/m:generateContent"
           l)
      ~response:G.Empty ()
  in
  List.iter
    (fun (l, client) ->
      where ?location:client
        (Printf.sprintf "Vertex AI, a model in %s%s" l
           (match client with Some c -> ", client in " ^ c | None -> ""))
        (generate l))
    [
      ("global", None);
      ("global", Some "eu");
      ("global", Some "europe-west1");
      ("eu", None);
      ("eu", Some "europe-west1");
      ("us", None);
      ("europe-west1", None);
      ("europe-west1", Some "eu");
      ("mars-1", None);
      (* A region's name not listed, at L-aiplatform (all its locational
         endpoints have that form); not a region's name, refused. *)
      ("mars-north1", None);
      ("mars-north01", None);
      ("Europe-west1", None);
    ];
  where ~location:"europe-west1"
    "Vertex AI, a publisher model (no location), client in europe-west1"
    (G.make ~meth:`GET ~base_url:root ~path:"/v1/publishers/google/models/m"
       ~response:G.Empty ())

(* Universe domains are host names: spliced into hosts. *)
let () =
  print_endline "== universe domains";
  List.iter
    (fun u ->
      Printf.printf "  %S: %s\n" u
        (match
           Gcloud_runtime.Endpoint.in_universe u
             "https://storage.googleapis.com/storage/v1/"
         with
        | url -> url
        | exception Invalid_argument m -> "Invalid_argument: " ^ m))
    [
      "example.goog";
      "s3nsapis.fr";
      "evil.example/x?";
      "evil.example#";
      "user@evil.example";
      "localhost";
      "a..b";
      "-a.b";
      "";
    ]

(* with_fields: the standard parameter fields (a partial response); on a
   paginated list, the next page token kept in the mask. *)
let () =
  print_endline "== with_fields";
  let show what (op : _ Gcloud_runtime.op) =
    Printf.printf "  %s: %s\n" what
      (String.concat "&"
         (List.map (fun (k, v) -> k ^ "=" ^ v) op.Gcloud_runtime.query))
  in
  let get =
    Gcloud_pubsub_v1.Projects.Topics.get ~topic:"projects/p/topics/t" ()
  in
  show "a get" (Gcloud_runtime.with_fields "name,labels" get);
  show "twice"
    (Gcloud_runtime.with_fields "name"
       (Gcloud_runtime.with_fields "labels" get));
  let list =
    Gcloud_pubsub_v1.Projects.Topics.list ~project:"projects/p" ~page_size:2 ()
  in
  show "a list, as given" (Gcloud_runtime.with_fields "topics(name)" list);
  List.iter
    (fun mask ->
      show
        ("a list's pages, " ^ mask)
        (Gcloud_runtime.Page.with_fields mask list))
    [
      "topics(name)";
      "nextPageToken,topics(name)";
      "topics(name),nextPageToken";
      "topics(name,nextPageToken)";
      " nextPageToken ";
      "*";
      "";
    ];
  (* BigQuery's tabledata.list and jobs.getQueryResults: pageToken. *)
  show "a list whose next token is pageToken"
    (Gcloud_runtime.Page.with_fields ~next:"pageToken" "rows,totalRows" list)

(* Doubles, as proto3's JSON mapping has them; a decimal beyond the range of
   doubles is refused (as protobuf-java's JsonFormat), one below it reads as 0
   or a subnormal (as protobuf-java and Python). *)
let () =
  print_endline "== doubles";
  let first e = List.hd (String.split_on_char '\n' e) in
  List.iter
    (fun s ->
      match Gcloud_runtime.decode_json Gcloud_runtime.double s with
      | Ok f -> Printf.printf "%s -> %h\n" s f
      | Error e -> Printf.printf "%s -> error %s\n" s (first e))
    [
      {|"1e400"|};
      {|"-1e400"|};
      {|"1e-400"|};
      {|"5e-324"|};
      {|"1.7976931348623157e308"|};
      {|"NaN"|};
      {|"-Infinity"|};
      {|"nan"|};
      {|"+Infinity"|};
      {|""|};
      "1e400";
      "-1e400";
      "1e-400";
      "null";
      "-0";
    ];
  List.iter
    (fun f ->
      match Jsont_bytesrw.encode_string Gcloud_runtime.double f with
      | Ok s -> Printf.printf "%h -> %s\n" f s
      | Error e -> Printf.printf "%h -> error %s\n" f (first e))
    [ -0.0; Float.nan; Float.infinity; Float.neg_infinity; 0.5 ];
  List.iter
    (fun s ->
      Printf.printf "double_of_string %S: %s\n" s
        (match Gcloud_runtime.double_of_string s with
        | Ok f -> Printf.sprintf "%h" f
        | Error e -> e))
    [ "1e400"; "1e-400"; "Infinity" ]

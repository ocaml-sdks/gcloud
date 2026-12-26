# Calling the generated API

Each API version is a library generated from its Discovery document,
packaged (`gcloud-api-storage.v1` is `Gcloud_storage_v1`) or generated in
your project by `gcloud-gen` under the name you give it ([Generating the
APIs you use](generating.md): `-o compute` gives `Compute`); here, Cloud
Run's is generated as `gcloud_run_v2`. Both are the same code, with the
same names. Its operations perform no I/O: they return a
`'a Gcloud_runtime.op`, which a runner sends (`Gcloud_lwt.run`,
`Gcloud_eio.run`, `Gcloud_async.run`) with a client.

## Names

- Resources are modules, nested as in the API:
  `Gcloud_pubsub_v1.Projects.Topics`, `Gcloud_run_v2.Projects.Locations.Services`.
  Methods are functions in snake case (`get_iam_policy`), with their
  parameters labelled: path parameters and required ones plain
  (`~bucket`), the others optional (`?max_results`), the request body
  `~body`, and a final `()`. A path parameter that Discovery gives a
  default (a string or an integer) is optional, that default when left
  out: Gmail's `?user_id`, `"me"`. A query parameter's default is the
  server's: documented, and nothing is sent when the argument is left
  out.
- Schemas are modules of the library's main module, with a type `t`, a
  `make` function and a `jsont` codec (`Gcloud_pubsub_v1.Topic`). Long
  prefixes are removed (`GoogleCloudRunV2Service` is `Gcloud_run_v2.Service`);
  members are in snake case (`messageRetentionDuration` is
  `message_retention_duration`), OCaml keywords get a `_` (`object_`).
- Enums are variants with an `Other of string` case for values added
  later. Documentation, deprecation, scopes, the HTTP request and the
  method's id are in each function's comment.
- The library also lists its API's endpoints (`endpoints`, `endpoint`,
  `locations`).

## Records: options and plain members

Discovery says nothing of which members are always there. Members are
`option`s, except in APIs defined by hand-written protos (Pub/Sub, Secret
Manager, Cloud Run, IAM, IAM Credentials, Resource Manager, Logging,
Firestore, Datastore, Cloud KMS, Cloud Tasks, Cloud Scheduler, Cloud
Functions, Monitoring, Artifact Registry), where a member matched to a
proto3 field without presence (a plain scalar, enum, list or map) is a
plain value. Such servers omit zero values from their JSON (checked live on
Pub/Sub, Secret Manager, Logging and Cloud Run), so absent means zero: `""`, `0`, `false`, `[]`, an empty map, the enum's
first value (usually `*_UNSPECIFIED`). The proto's `optional` fields,
messages, `oneof` members, timestamps, durations and field masks stay
options. REST-first APIs (Storage, Compute, BigQuery) keep options
everywhere. `make` takes every member as an optional argument.

<!-- example: generated_api.ml records -->
```ocaml
let topic =
  Gcloud_pubsub_v1.Topic.make ~name:"projects/p/topics/t"
    ~labels:(Gcloud_runtime.String_map.singleton "env" "dev")
    ()

(* Plain members (proto3 fields without presence): *)
let _ : string = topic.name
let _ : string Gcloud_runtime.String_map.t = topic.labels

(* A message, a duration: options. *)
let _ : Ptime.Span.t option = topic.message_retention_duration

(* Storage is REST-first: every member is an option. *)
let bucket = Gcloud_storage_v1.Bucket.make ~name:"b" ~location:"EU" ()
let _ : string option = bucket.name
```

Consequences: a zero value is not sent, so setting a plain member to zero
in an update needs its name in the `updateMask`; and a response trimmed by
`fields`, a view or a read mask reads as zero where a member was left out.

## Unions: oneof groups

A proto `oneof` (at most one of its members set) is one record field named
after the group, an option of a variant declared with the record's type,
one constructor per member: Secret Manager's `Secret.expiration`
(`Expire_time of Ptime.t | Ttl of Ptime.Span.t`), Logging's
`LogEntry.payload`, Pub/Sub's `SeekRequest.target`, the `result` of
long-running operations (`Error of Status.t | Response of ...`), Firestore's
`Value.value_type` (`Null_value`, a constant constructor, for JSON
`null`). That is 113 groups in 14 of the packaged APIs, and every API
generated with annotations (`gen/annotations`) has them. A group needs two
members or more in the document, all of the proto's alternatives: a
single-member `oneof`, or one Discovery has only part of, stays members of
their own.

<!-- example: generated_api.ml unions -->
```ocaml
module Sm = Gcloud_secretmanager_v1

(* A secret expires at a time or after a duration: one field. *)
let secret =
  Sm.Secret.make
    ~replication:
      (Sm.Replication.make ~replication:(Automatic (Sm.Automatic.make ())) ())
    ~expiration:(Ttl (Ptime.Span.of_int_s 3600))
    ()

(* The server answers with the time (expireTime), whichever was sent. *)
let expires (s : Sm.Secret.t) =
  match s.expiration with
  | Some (Expire_time t) -> Some t
  | Some (Ttl _) | None -> None

(* A log entry's payload: text, a JSON object or a protocol buffer. *)
let entry =
  Gcloud_logging_v2.Log_entry.make ~payload:(Text_payload "started") ()
```

The JSON is unchanged: the chosen member is sent, under its own name.
Decoding never fails because of a group: no member (or `null`) is `None`;
of several members (which a server should not send), the first in the
document's order is kept; a member the document does not list is skipped,
as any unknown member. Where such a schema is a merge-patch body (none in
the packaged APIs), `patch ~g:(Some (Some c))` sets the member and sends
the others as `null`, `~g:(Some None)` removes them all, and read-only
members are left out. A new member of a group in a later version of the
API is a new constructor.

## Types

| Discovery | OCaml |
|---|---|
| `google-datetime` | `Ptime.t` (proto3's `Timestamp`: RFC 3339, read with any offset, written in UTC with 0, 3, 6 or 9 fractional digits) |
| `date-time` (Storage, Drive) | `Ptime.t` (RFC 3339, read leniently) |
| `date` | `Ptime.date` |
| `google-duration` | `Ptime.Span.t` (`"3.5s"` on the wire) |
| `google-fieldmask` | `string list` (`updateMask`) |
| `int64`, `uint64` | `int64` (strings on the wire, read from numbers too) |
| `uint32` | `Gcloud_runtime.Uint32.t` in records, `int` for parameters |
| `byte` | decoded bytes, a `string` (sent in base64; base64url where the API's documentation says so, as Gmail's `raw`; read in either alphabet, padded or not, line breaks skipped; a malformed value, with a character of neither alphabet or a misplaced `=`, is a decoding error) |
| `any`, `google.protobuf.Struct` | `Jsont.json` |

The codecs of proto3's JSON mapping (`google-datetime`,
`google-duration`, `google-fieldmask`, `int64`, `uint64`, `byte`, the
doubles' `"NaN"` and `"Infinity"`) are
[protojson-jsont](https://github.com/ocaml-sdks/protojson-jsont)'s,
named in `Gcloud_runtime`. A malformed value fails decoding; a value read
back is the same instant or number, not the same text.
`Gcloud_runtime.timestamp`, `date_time`, `duration`, `field_mask` and
their `_of_string` and `_to_string` convert.

## Pages

A paginated method returns a `('response, 'item) Gcloud_runtime.Page.t
op`: one page, with `items`, `next_page_token` and the whole `response`
(Storage's `prefixes`, say). `all` and `items` follow the tokens, in the
query or in the request body as the method takes them, and fail with
`Page_cycle` on a token already sent; `fold_pages` gives each page.

<!-- example: generated_api.ml pages -->
```ocaml
let topics client ~project =
  (* One page: the items, the next page token and the whole response. *)
  let* page =
    Gcloud_lwt.run client
      (Gcloud_pubsub_v1.Projects.Topics.list ~project ~page_size:10 ())
  in
  Printf.printf "%d topics on the first page\n" (List.length page.items);
  (* Every page, as a list or as they come. *)
  let* all =
    Gcloud_lwt.all client (Gcloud_pubsub_v1.Projects.Topics.list ~project ())
  in
  let* () =
    Lwt_seq.iter
      (fun (t : Gcloud_pubsub_v1.Topic.t) -> print_endline t.name)
      (Gcloud_lwt.items client
         (Gcloud_pubsub_v1.Projects.Topics.list ~project ()))
  in
  Lwt.return all
```

The standard parameter `fields` asks for a partial response
(`Gcloud_runtime.with_fields`; members left out read as absent, or zero
for plain members). On a list, `Page.with_fields` keeps `nextPageToken`
in the mask: without it, a list stops after its first page (BigQuery's
`tabledata.list` and `jobs.getQueryResults` name it `pageToken`:
`~next:"pageToken"`). Some APIs
answer few members unless asked (Drive's `files.list`: `id`, `name`,
`mimeType` and `kind`).

<!-- example: generated_api.ml fields -->
```ocaml
(* A partial response: the names only (labels and the rest read as
   absent), nextPageToken kept in the mask for the pages. *)
let topic_names client ~project =
  Gcloud_lwt.all client
    (Gcloud_runtime.Page.with_fields "topics(name)"
       (Gcloud_pubsub_v1.Projects.Topics.list ~project ()))
```

Where Discovery does not say which member holds the items, `gen/pages.json`
does; Compute's `aggregatedList` pages have the map's bindings as items.
Every page has every scope (those without items on that page carry a
warning only; `maxResults` counts the items), so `all` and `items` give a
scope once per page: merge the bindings by key.

## Long-running operations

A method starting a long-running operation returns an
`'a Gcloud_runtime.Operation.t`, typed by its result where Google's protos
say it (`unit` for `google.protobuf.Empty`, `Jsont.json` otherwise:
`Gcloud_runtime.Operation.with_result` types it). `Operation.wait` polls
the API's `operations.get` with backoff and jitter until it is done or a
deadline passes, starting from the operation in hand (no request if it
is done already); `run_and_wait` starts and waits; `cancel` where the API
can. Compute's operations are waited for with its blocking `wait` method.

<!-- example: generated_api.ml operations -->
```ocaml
let deploy client ~parent ~image =
  let service =
    Gcloud_run_v2.Service.make
      ~template:
        (Gcloud_run_v2.Revision_template.make
           ~containers:[ Gcloud_run_v2.Container.make ~image () ]
           ())
      ()
  in
  (* Gcloud_runtime.Operation.t, typed by its result: the service. *)
  let* (s : Gcloud_run_v2.Service.t) =
    Gcloud_lwt.Operation.run_and_wait ~deadline:600. client
      (Gcloud_run_v2.Projects.Locations.Services.create ~parent
         ~service_id:"hello" ~body:service ())
  in
  Lwt.return s.uri
```

For anything else that has to be waited for (a resource reaching a
state, a job of an API without operations), `Gcloud_lwt.poll client
ready op` sends `op` until `ready` of its answer is `Some r`: openapi-gen's
`poll`, with `run`'s requests and the client's settings, growing
delays, an optional
`~deadline` (then `Operation_timeout`, named after the request's path),
and `~first`, an answer already in hand. `Operation.wait` is the one for
long-running operations: it knows how to poll each API's, and gives
their typed result or `Operation_failed`.

## Streamed answers

An answer that comes as it is produced, as server-sent events or JSON
Lines, is read with `Gcloud_lwt.stream_with client decoder op` (Eio's
and Async's alike): openapi-gen's `stream_with`, with `run`'s requests
and the client's settings. The decoder (`Openapi_runner.Stream.sse_json codec`,
`json_lines codec`, or one of its own) cuts the body into items, each
given to `~on_item` as it arrives, and builds a result once the body has
ended. Retries happen until the first item, so that no item comes
twice: a failure before it, such as an error event that the decoder
raises, is retried only as the client's verdict says (below); after it,
a body
broken off is a transport error, not an end. Raising from `on_item` stops
the stream and closes the connection, as cancelling the Lwt promise or
the Eio fiber does. The client's timeout bounds each wait for the body
(a stream
lasts as long as it keeps moving, and `on_item`'s time does not count
unless `~count_pauses:true`); `~deadline` bounds the whole call, its
retries and its body, and fails it with `Other (Deadline _)`, not a
transport error.

`with_stream client decoder op f` reads the same items as they are
wanted, rather than as they come: `f` gets a reader, whose `next ()` gives
the next item (`None` at the end) and whose `result ()` is the decoder's
result once the end has come. It suits code that hands the items on, as
a stream or an iterator of its own, or stops at any point: the connection
is closed once `f` is done, whether the body was read to its end or not.
The client's timeout bounds each wait within `next`, not `f`'s time
between two reads; with `~count_pauses:true`, that time counts too, as in a body read
through `with_response_body`. `with_response_body` gives the raw body of
one attempt instead, read on demand, for code that cuts it and retries on
its own (the Vertex AI layer's streams).

A client's verdict (`Client.with_ ~verdict`) is a function of
openapi-gen's error and of the verdict that `Gcloud_runtime.retry_rules`
gave it (with the server's delay), whose answer every call that retries
applies as it is: for a stream, an
error event before the first item can be retried with `Retry { delay =
None; safe = true }`; for a `POST` the API documents as safe to send again
after a `503`, the same; `Fail` stops the retries of an idempotent call.
The client's retry policy still bounds them.

Over REST, Google answers a server-streaming method with one JSON array,
which `run` reads whole for the methods that `gen/annotations` marks
(`Gcloud_runtime.stream`). A method that takes
`alt=sse` in its query, as Gemini's `streamGenerateContent`, answers
server-sent events instead; an error that ends such a stream comes as an
event with an `error` member, with the status 200, for the item's codec
or `on_item` to look for.

## Errors and retries

`Gcloud_runtime.Error` carries:

- `Api e`: `e.code` (the HTTP status), `e.message`, `e.status`
  (`NOT_FOUND`, `ALREADY_EXISTS`, ...), `e.details` and, for Storage,
  Compute and BigQuery, the older `e.errors` items;
  `Gcloud_runtime.Details` decodes the details (`ErrorInfo`, `RetryInfo`,
  `BadRequest`, `QuotaFailure`, ...) and `error_reason` the reason;
- `Auth _`, `Other _` (transport, timeout, decoding), `Page_cycle _`,
  `Operation_failed _`, `Operation_timeout _`.

<!-- example: generated_api.ml errors -->
```ocaml
let create_topic client ~name =
  Lwt.catch
    (fun () ->
      Gcloud_lwt.run client
        (Gcloud_pubsub_v1.Projects.Topics.create ~name
           ~body:(Gcloud_pubsub_v1.Topic.make ~name ())
           ()))
    (function
      | Gcloud_runtime.Error (Api e) when e.status = Some "ALREADY_EXISTS" ->
          Gcloud_lwt.run client
            (Gcloud_pubsub_v1.Projects.Topics.get ~topic:name ())
      | Gcloud_runtime.Error (Api e) ->
          (match Gcloud_runtime.Details.error_info e with
          | Some { reason = "SERVICE_DISABLED"; metadata; _ } ->
              prerr_endline
                ("enable "
                ^ Option.value
                    (List.assoc_opt "service" metadata)
                    ~default:"?")
          | _ -> ());
          Format.eprintf "%a@." Gcloud_runtime.pp_api_error e;
          Lwt.fail (Gcloud_runtime.Error (Api e))
      | e -> Lwt.fail e)
```

Retries (the client's policy, `Gcloud_runtime.Retry.default`: 2 retries):
rate limits (429, and a 403 whose older-form reason is
`rateLimitExceeded`, `userRateLimitExceeded` or `apiLimitExceeded`)
whatever the method; transport errors, 408 and 5xx only if the request is
idempotent by its HTTP method (`GET`, `PUT`, `DELETE`), unless the
operation is made idempotent (`Gcloud_runtime.with_idempotent true op`); never
another 403 or a 409. A request that httpc did not send at all (its
connection failed first, the attempt's timeout ran out before the request
went out, or an HTTP/2 server refused its stream unread)
fails with `Other (Not_sent _)` rather than a transport error, and is
retried whatever its method; with one attempt (`with_response_body`,
`Retry.none`), the caller may send it again: media downloads and Vertex
AI's generations do (`Gcloud_runtime.failure_verdict`). A request that
httpc cannot send at all (its client closed, its URL or the request
invalid) fails at once with `Other (Unsendable _)`, and nothing sends it
again. Under js_of_ocaml, `fetch` cannot tell such failures, and gives a
transport error. The delay is
`Retry-After`, else `RetryInfo`, else exponential backoff with jitter.
A client's policy, log function and response cache (for `GET`s with an
`ETag`) are `Gcloud_runtime.Retry`, `Log` and `Cache` (openapi-gen's
`Openapi_runner`'s):

<!-- example: generated_api.ml retries -->
```ocaml
let client () =
  Gcloud_lwt.Client.default
    ~retry:(Gcloud_runtime.Retry.make ~max_retries:5 ~max_delay:30. ())
    ~log:(Gcloud_runtime.Log.to_stderr ~name:"my-app")
    ~cache:(Gcloud_runtime.Cache.lru ())
    ()
```

## Patches

The `PATCH` methods of APIs with merge-patch semantics (Storage, Compute,
BigQuery, Cloud SQL, and older APIs whose documents say "supports patch
semantics": Drive, Calendar, Tasks...) take a patch, not a record: the
body schema's `patch` constructor (`Gcloud_storage_v1.Bucket.patch`) says
what changes.

- A member left out is unchanged, `~x:(Some v)` sets it, `~x:None`
  removes it (sent as `null`). Some servers ignore `null` for some
  scalars: Storage's `defaultEventBasedHold` (clear it with `Some false`),
  BigQuery's `description` and `friendlyName` (`Some ""`).
- A map takes optional values: `Some v` sets an entry, `None` removes
  it, the entries not named are unchanged; `~labels:None` removes the
  map, `Some String_map.empty` changes nothing.
- A nested object takes its own patch (`Bucket_lifecycle.patch`), merged
  member by member; `X.patch_of v` sets what a record `v` has, `X.patch_of
  ~before v` replaces the object exactly.
- An array is replaced whole; read-only members are not arguments.

`patch_of ~before after` is the patch turning `before` into `after` (a
copy of it, changed): equal members left out, removed ones `null`;
read-only members left out, nested ones too (paths listed by the
generator), and an object this leaves empty (`{"config":{}}` would
create `config`).
A patch is JSON (`(p :> Jsont.json)`, `patch_jsont`). Records, and the
`update` (`PUT`) methods replacing a resource, are unchanged; `PATCH`
methods taking an `updateMask` keep their record.
`Gcloud_runtime.with_nulls` adds `null`s to any request body. In a binding
generated with only some methods (`gcloud-gen --methods`), a schema has
these constructors when the body of a merge-patch method kept reaches it:
keep the `patch` method you call.

<!-- example: generated_api.ml patch -->
```ocaml
module S = Gcloud_storage_v1
module String_map = Gcloud_runtime.String_map

(* Remove the label env and the lifecycle rules, set the label team,
   change nothing else. *)
let clean client ~bucket =
  Gcloud_lwt.run client
    (S.Buckets.patch ~bucket
       ~body:
         (S.Bucket.patch
            ~labels:
              (Some
                 String_map.(empty |> add "env" None |> add "team" (Some "a")))
            ~lifecycle:None ())
       ())

(* The difference of two records: the bucket read, then changed. *)
let unlabel client ~bucket =
  let* (b : S.Bucket.t) = Gcloud_lwt.run client (S.Buckets.get ~bucket ()) in
  let after =
    { b with labels = Option.map (String_map.remove "env") b.labels }
  in
  (* {"labels":{"env":null}} *)
  let body = S.Bucket.patch_of ~before:b after in
  Gcloud_lwt.run client
    (S.Buckets.patch ~bucket ?if_metageneration_match:b.metageneration ~body
       ())
```

APIs defined by protos take an `updateMask` instead: the members it names
are set, zero values included.

<!-- example: generated_api.ml mask -->
```ocaml
(* Proto-backed APIs update what the mask names, zero values included. *)
let clear_labels client ~name =
  Gcloud_lwt.run client
    (Gcloud_pubsub_v1.Projects.Topics.patch ~name
       ~body:
         (Gcloud_pubsub_v1.Update_topic_request.make
            ~topic:(Gcloud_pubsub_v1.Topic.make ~name ())
            ~update_mask:[ "labels" ] ())
       ())
```

## Endpoints

Operations go to their API's root URL (`https://pubsub.googleapis.com/`),
except:

- Secret Manager: a request naming a location
  (`projects/P/locations/europe-west1/secrets/S`) goes to that location's
  regional endpoint, which alone serves it (`Invalid_argument`, before any
  request, if the API lists none there); its other requests go to the
  global endpoint.
- A client made with `~location:"europe-west1"` sends every request to its
  API's regional endpoint there, and fails with `Invalid_argument`, before
  any request, if the API lists regional endpoints but not there (no
  silent fallback to the global endpoint). An API that lists no regional
  endpoint at all (IAM Credentials, IAM, Resource Manager, Cloud Tasks,
  Cloud Functions, Monitoring among the packaged ones) has none to choose:
  its requests go to its global endpoint, so that a located client serves
  every API (a Storage client signing URLs through IAM Credentials).
- `Gcloud_runtime.Endpoint.at` chooses the endpoint of one operation.
- `~universe_domain` (else `GOOGLE_CLOUD_UNIVERSE_DOMAIN`, else the
  credentials'; a host name, else `Invalid_argument`) moves
  `*.googleapis.com` hosts to another universe
  (offline tests only); `~base_url` replaces everything (emulators).

<!-- example: generated_api.ml endpoints -->
```ocaml
let regional creds ~topic ~body =
  (* Every request of this client goes to its API's endpoint in
     europe-west1 (or fails if the API has none there). *)
  let client =
    Gcloud_lwt.Client.of_credentials ~location:"europe-west1" creds
  in
  Gcloud_lwt.run client
    (Gcloud_pubsub_v1.Projects.Topics.publish ~topic ~body ())

(* One operation at a chosen endpoint. *)
let one client ~topic ~body =
  Gcloud_lwt.run client
    (Gcloud_runtime.Endpoint.at "europe-west1"
       (Gcloud_pubsub_v1.Projects.Topics.publish ~topic ~body ()))
```

mTLS endpoints are not supported.

## Client settings

`run client op`, `fold_pages client f acc op`, `all client op` and
`items client op` send their requests with the client's settings, the
page functions each page's request. `Client.with_ c` is the client `c`
with other settings for the calls that need them; it shares the
credentials, the cache and the connections of `c`:

- `?timeout`: per attempt, in seconds;
- `?retry`: the retry policy;
- `?follow_redirects` (default: yes);
- `?headers`: added, replacing the operation's and the client's of the
  same name; client headers, so not `Authorization`, `x-goog-api-key` nor
  `x-goog-user-project` (below);
- `?on_response`: the status and headers of every response;
- `?on_retry`: called before each retry with the attempt that failed
  (from 1), the delay before the next one and the runner's error
  (`Openapi_runner.error`; `Gcloud_runtime.of_runner_error` gives the
  `Gcloud_runtime.error` the call would fail with);
- `?verdict`: how a failure is retried, given the runner's error and the
  verdict of `Gcloud_runtime.retry_rules`;
- `?credentials`: with `~credentials:false`, the requests carry none of
  the client's credentials (no token, which is not fetched, no API key,
  no quota project), for a URL that carries its own authorization, such
  as a signed URL; plain `http` is then refused only to another host
  than this machine and its local link, unless the client allows it
  ([Plain http](getting-started.md#plain-http)). The requests go where
  any other goes (the client's `base_url` if it has one).

The settings not given are those of `c`, and the callbacks are called
after those of `c`. Whether a request may be sent again after a failure
belongs to the operation: `Gcloud_runtime.with_idempotent true op` for a
`POST` that changes nothing, such as Pub/Sub's `pull` (by default, its
HTTP method says; pages are requested as idempotent unless the operation
says otherwise).

The calling form (the names and the order of the arguments) is the same
in every SDK built on openapi-gen: `Openapi_lwt.CALLS` and
`Openapi_lwt.PAGES` state it (and Eio's and Async's), with each SDK's
own client and pages, and `Gcloud_lwt`, `Gcloud_eio` and `Gcloud_async`
satisfy them, `poll`, `stream_with` and `fold_pages_until` included.

`Client.make ?cache` keeps `ETag`ged answers and sends `If-None-Match`
(entries keyed by the request's headers, the token included).

`Client.make`, `of_credentials` and `default` take `?headers`, sent with
every request of the client: calls, pages, the polls of long-running
operations, media requests, those to an upload's session URI included
(whatever its host, and although they carry no credentials). They replace
the operation's headers of the same names, in any case: those it was
generated with and those of `Gcloud_runtime.with_headers`; those of
`Client.with_ ~headers` replace them in turn. Credentials and the quota project are not
client headers: `Authorization`, `x-goog-api-key` and
`x-goog-user-project` fail with `Invalid_argument` (give them as the
client's `auth`, credentials or `~quota_project`); a `User-Agent` or
`Content-Type` is ignored (`~user_agent`). Client headers are not sent to
token endpoints. Put no secret in them.

<!-- example: generated_api.ml client-settings -->
```ocaml
let get client ~bucket =
  let client =
    Gcloud_lwt.Client.with_ ~timeout:5.
      ~headers:[ ("x-goog-request-params", "bucket=" ^ bucket) ]
      ~on_response:(fun ~status ~headers:_ -> Printf.eprintf "%d\n" status)
      ~on_retry:(fun ~attempt ~delay _ ->
        Printf.eprintf "attempt %d failed, next in %.1f s\n" attempt delay)
      client
  in
  Gcloud_lwt.run client (Gcloud_storage_v1.Buckets.get ~bucket ())
```

`GCLOUD_LOG=info` logs retries and failures on stderr, `GCLOUD_LOG=debug`
every request; API keys, upload session URIs and other secrets in URLs are
redacted (`Gcloud_runtime.log_redact`). `GCLOUD_LOG=trace` adds the
bodies of API requests and responses, the application's data, which
may be confidential: for debugging only. The bodies of secret
operations are in no log event, whatever the logger: the token
endpoints' requests, and the generated operations whose bodies hold
secrets or credentials: Secret Manager's `access` of a secret version,
`addVersion` and `enableManagedRotation` (global and regional), IAM
Credentials' `generateAccessToken`, `generateIdToken`, `signBlob` and
`signJwt`, Storage's `projects.hmacKeys.create`, Firestore's
`projects.databases.userCreds.create` and `resetPassword`
([Authentication](authentication.md#tokens-in-logs)). Their
operations are made with `~secret:true`, and their documentation says
so ("Secrets"); `gcloud-gen` marks them by their Discovery method ids,
in every version of their API, and fails, naming the method, on a whole
document of a version that has one of them but lacks it.

## API versions

A Discovery document may name, for each method, the dated interface it
describes (`apiVersion`): each method of Compute's `v1`, whose document is
the interface `2026-11-01`. Its operation sends it as the header
`x-goog-api-version`, as Google's own clients do; without it Compute
answers as its legacy `v1`, whose members differ and which lacks some
of the document's methods. The method's docs say it ("Sends", "API
version"). The polls of a long-running operation it starts send the same
version, as do its media requests (but those to a resumable upload's session URI, which
Google's clients send without it).

A header of that name given with the call replaces it, in any case, and
only one is sent: `Gcloud_runtime.with_headers [ ("x-goog-api-version",
"2026-09-01") ] op`, or the client's `Client.with_ ~headers` (which
replaces both).
The polls of an operation keep the version of the method that started
it, whatever its call sent; to poll under another, run
`Gcloud_runtime.Operation.get o` with `with_headers`.

To choose a version for every call of a client that calls Compute only,
give it as a client header ([Client settings](#client-settings)): it
replaces the operation's on every request of the client, the polls of its
operations included, and so does it replace `with_headers`' (`Client.with_
~headers` still replaces it):

<!-- example: generated_api.ml client-headers -->
```ocaml
(* Every request of this client, and the polls of its operations, under
   Compute's version 2026-09-01. *)
let client () =
  Gcloud_lwt.Client.default
    ~headers:[ ("x-goog-api-version", "2026-09-01") ]
    ()
```

A client header goes to every API called with that client (one client
serves every API): this client sends Compute's version to Cloud Storage,
Pub/Sub or any other API it calls as well. To give a version to Compute
only, give it per call (`Gcloud_runtime.with_headers`), or keep a client
for Compute alone (`Client.with_ ~headers`).

Compute lists the versions it accepts when given one it does not know
(400 `INVALID_ARGUMENT`); `v1` is its legacy one.

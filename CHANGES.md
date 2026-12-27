## 0.1.0 (unreleased)

First release. OCaml 4.14 or later for `gcloud`, `gcloud-lwt`,
`gcloud-auth-service-account`, `gcloud-auth-consent`, the API packages, `gcloud-gen`,
`gcloud-services` and `gcloud-services-lwt`; OCaml 5.1 or later for
`gcloud-eio`, `gcloud-async`, `gcloud-services-eio` and
`gcloud-services-async`. On openapi-gen `1c7efe7`, navette `d46cc04`
(navette-kit, navette-httpc and its drivers, as their version 0.1) and
protojson-jsont `d76bd26` (pinned). The gRPC packages: `gcloud-grpc`, `gcloud-grpc-lwt`,
`gcloud-proto-pubsub` and `gcloud-proto-bigquery-storage` on OCaml 4.14
or later, `gcloud-grpc-eio` and `gcloud-grpc-async` on 5.1 or later, on
httpc and its drivers at the same navette commit;
`gcloud-bigquery-storage` and `gcloud-bigquery-storage-lwt` on OCaml
4.14 or later, `gcloud-bigquery-storage-eio` and
`gcloud-bigquery-storage-async` on 5.1 or later, on the fork of
avro-simple `ocaml-sdks/avro-simple` at `4190c9a` (pinned).

### The generated APIs

- `gcloud-gen`: bindings to Google's REST APIs from their Discovery
  documents, on [openapi-gen](https://github.com/ocaml-sdks/openapi-gen)'s
  generator: one library per API version, a module per schema and per
  resource (nested as the API's: `Gcloud_pubsub_v1.Projects.Topics`), the
  API's documentation converted to odoc. Every one of the 523 documents of
  the Discovery directory generates and compiles.
- Generation-first: Google's APIs are generated in the user's project by
  a dune rule, normally the methods it calls (below), with the pagination
  overrides and annotations of the 311 preferred versions installed with
  `gcloud-gen`, and `gcloud-gen-fetch`. Packaged: the eight APIs the
  service layers use, `gcloud-api-<api>` with a library per version
  (`gcloud-api-storage.v1`, `Gcloud_storage_v1`): BigQuery, Datastore,
  Firestore, IAM Credentials, Logging, Pub/Sub, Secret Manager, Cloud
  Storage (19 packages in all). Compute Engine, Cloud Run, IAM, STS,
  Resource Manager, Cloud KMS, Cloud Tasks, Cloud Scheduler, Cloud
  Functions, Monitoring, Artifact Registry, Discovery, Gmail, Sheets and
  Drive, packages during the preparation, are generated like any other
  (`examples/workspace`: Gmail, Sheets and Drive's methods in a project).
- Subsets: `gcloud-gen --methods FILE` generates the methods of a file
  (Discovery ids, with or without the API's prefix, `instances.*` for a
  prefix; an id matching nothing is an error, with the nearest one), the
  `operations.get` and `operations.cancel` their long-running operations
  are polled with, and the schemas they reach, as the whole binding names
  and generates them. `gcloud-gen --fetch API VERSION --methods FILE`
  writes the Discovery document pruned to them (Compute's four instance
  methods: 160 kB of 6.4 MB), which generates the same code as the whole
  one with `--methods` and records its source and the names its schemas
  alone would not give (member `x-gcloud-gen`); `--prune` prunes a local
  one, `--list-methods` lists the ids. `--fetch` tries again after a
  failure that may not last (no connection, a timeout, a reset, a 408,
  429 or 5xx), 6 more times at most, after 1 to 32 s, none starting more
  than 5 minutes after the first, and fails at once on another status,
  such as a 404, or when curl fails for a reason of its own; each attempt
  has 20 s to connect and 120 s in all. `gen/update-spec.sh` downloads the
  same way. `gcloud-gen DOCUMENT -o NAME`
  writes a binding as one module, `NAME.ml` and `NAME.mli`, for a dune
  rule with fixed targets and a library without flags (a subset of a few
  hundred methods compiles in seconds; whole APIs stay in several modules,
  `--dune-inc`, which takes `--methods` too). `gcloud-gen --fetch`
  downloads with `curl`; `gcloud-gen-fetch` is now a wrapper of it. In a
  subset, a schema has the merge-patch constructors when a kept
  merge-patch method's body reaches it.
  `doc/generating.md`, `examples/generate_subset`, `dev/notes/subset.md`.
- Records follow the proto3 presence rule where the API has hand-written
  protos (plain scalars, enums, lists and maps are plain values, absent
  meaning zero); everything else is an `option`. Times are `Ptime`
  values, durations `Ptime.Span.t`, field masks `string list`, 64-bit
  integers `int64`, `uint32` a checked type, bytes decoded (either
  base64 alphabet, padded or not; a malformed value, such as a last
  group of one character or a misplaced `=`, is a decoding error).
- The codecs of proto3's JSON mapping are
  [protojson-jsont](https://github.com/ocaml-sdks/protojson-jsont)'s,
  named in `Gcloud_runtime`: timestamps (`google-datetime`,
  `Gcloud_runtime.timestamp`: RFC 3339 in its strict form, read with any
  offset and at most 9 fractional digits, written in UTC with 0, 3, 6 or
  9 of them), durations, field masks, 64-bit integers (read from
  numbers or strings, exponent notation included), bytes and doubles.
  `date-time` members, of APIs that are not proto3's (Storage, Drive),
  keep openapi-gen's lenient reading (`Gcloud_runtime.date_time`).
- A path parameter that Discovery gives a default is an optional
  argument, that default when left out: Gmail's `?user_id` (`"me"`), in
  its 79 methods and 6 media variants, the only such parameters of the
  523 documents (a call with `~user_id:"me"` still compiles). A query
  parameter's default is the server's: documented, nothing sent.
- Proto `oneof` groups are unions: one field named after the group, of a
  variant with a constructor per member (Secret Manager's
  `Secret.expiration`: `Expire_time of Ptime.t | Ttl of Ptime.Span.t`;
  Firestore's `Value.value_type` with `Null_value` for `null`; the
  `result` of operations), in 14 of the 23 APIs packaged during the
  preparation (113 groups) and
  any API generated with annotations; groups of two members or more,
  complete in the document. Decoding never fails because of a group (of
  several members, the first is kept). openapi-gen's `x-oneof`.
- Pagination (`all`, `items`, `fold_pages`; tokens in the query or the
  body; a token already sent is an error, `Page_cycle`, checked for a
  token in the query by openapi-gen's `Openapi_runner.page_sent`, whose
  `Openapi_runner.Page_cycle` becomes it through `of_runner_error`, with
  the value of its `cursor`; overrides where Discovery does not say which member
  holds the items), typed long-running operations (result types from the
  protos' `operation_info`; Compute's own operations; waited for with
  openapi-gen's poll loop, `Openapi_runner.Poll.Make`: no request for an
  operation already done, the first poll after the first delay, Compute's
  blocking `wait` sent again at once, its last attempt cut at the
  deadline; a timeout is `Operation_timeout`), Google's errors and their
  typed details.
- Merge patches: the `PATCH` methods of Storage, BigQuery, Compute, Cloud
  SQL and the older APIs documenting patch semantics take a patch
  built by their body schema's generated `patch` constructor (a member
  left out is unchanged, `None` removes it, `Some v` sets it; map entries
  set or removed one by one; nested objects patched) or `patch_of ~before
  after` (the difference of two records; read-only members left out, as
  `patch` leaves them out, nested ones too, an object left empty by this
  too); `Gcloud_runtime.with_nulls`
  adds `null`s to any body. The constructors are openapi-gen's
  (`Profile.merge_patch`; `Gcloud_runtime.Patch` is `Openapi_runtime.Patch`),
  gcloud's rule choosing the methods.
- Endpoints: regional endpoints by the resource's location (Secret
  Manager, a location without one refused; Vertex AI, `eu` and `us` on
  `aiplatform.{eu,us}.rep`, a region `L` on `L-aiplatform`, `global` on
  the root, whatever the client's `~location`), by the client's `~location`
  (strict; the APIs without any regional endpoint, such as IAM
  Credentials, stay global), or per operation; universe domains (host
  names only).
- Member and parameter names in snake case, an acronym followed by a
  plural `s` or a version `v` kept as one word (openapi-gen `f1b292b`,
  the rule narrowed in `7668ce7`): Compute's `Network.ipv4_range` and
  `gateway_ipv4`, `PreservedState` and `StatefulPolicyPreservedState`'s
  `external_ips` and `internal_ips` (were `i_pv4_range`,
  `gateway_i_pv4`, `external_i_ps`, `internal_i_ps`); no other name of
  the packaged APIs changed. Enum constructors keep the API's spelling.
- Path parameters `.` or `..` are refused (openapi-runtime's
  `path_segment`, `path_reserved`): curl and fetch would resolve them.
- Firestore's resource names in paths (`{+name}`, `{+parent}`,
  `{+database}`) keep only letters, digits, `-._~` and slashes
  (openapi-gen's `Profile.path_encoder` with `path_strict`), as the
  Firestore layer did on its own: Firestore reads a `+` in a path as a
  space and a final `:verb` as a method, so a document id `pl+us` or
  `x:commit` named another document, or none, through the generated
  operations. Other APIs keep `path_reserved` (Pub/Sub takes `%2B`
  literally).
- Doubles as proto3 JSON writes them: NaN and the infinities sent and
  read as `"NaN"`, `"Infinity"`, `"-Infinity"` (`Gcloud_runtime.double`;
  openapi-gen's codec writes them as `null`, which Firestore stores as
  null): 35 files of 10 APIs. A decimal beyond the range of doubles
  (`1e400`, a number or a string) is refused, as protobuf-java refuses
  it.
- Server-streaming methods, whose REST answer is one JSON array of
  responses, return lists: Firestore's `batchGet`, `runQuery`,
  `runAggregationQuery` and `executePipeline` (annotated in
  `gen/annotations`, section `streaming`; other APIs' such methods are
  not annotated yet). Their errors, an array whose first element is the
  error object, are read as Google's errors (`Api`); an element carrying
  an error after results (the status that ends a stream, answered 200)
  fails the call too (`Gcloud_runtime.stream`), instead of a truncated
  list.
- API versions: a method's `apiVersion` (every method of Compute's `v1`,
  whose document is its dated interface `2026-11-01`; no other packaged
  API has one) is sent as the header `x-goog-api-version`, as Google's Go
  generator does, with its request, its media requests (not those to a
  resumable upload's session URI) and the polls of the operation it starts
  (`Gcloud_runtime.Operation.standard` and `self_link` take `?headers`).
  Compute answered every call as its legacy `v1` before: 7 methods of the
  generated API failed (404 "Method ... not found for api_version: v1"),
  and the answers were not the document's interface. A call's header of
  that name (`Gcloud_runtime.with_headers`, a runner's `run ~headers`)
  replaces it, in any case; a client's (`Client.make ~headers`) replaces
  it for every request of the client, polls included; the method's docs
  give the version. The header is one the operation always sends
  (openapi-gen's `Profile.operation_headers`, its docs' "Sends"), so a
  method with an `apiVersion` is generated whatever its other headers and
  response; the poller of the operation it starts is given the version by
  `gcloud-gen`.
- Methods whose bodies hold secrets are generated as secret operations
  (`~secret:true`, their docs' "Secrets"), whose bodies, the request's
  and the response's, are in no log event of the runners, whatever the
  logger: Secret Manager's `access` of a secret version, `addVersion`
  and `enableManagedRotation` (global and regional), IAM Credentials'
  `generateAccessToken`, `generateIdToken`, `signBlob` and `signJwt`,
  Storage's `projects.hmacKeys.create` and Firestore's
  `projects.databases.userCreds.create` and `resetPassword`, in every
  version of their API. `gcloud-gen` marks them by their Discovery method ids
  (openapi-gen's `x-openapi-gen-secret`), and fails on a whole document
  of a version that has one of them but lacks it, naming the method, so
  that a renamed method does not lose its mark unseen.

### Running them

- `gcloud-lwt` (with openapi-lwt's default backend, httpc, natively,
  or its `fetch` backend under js_of_ocaml and wasm_of_ocaml),
  `gcloud-eio` (httpc), `gcloud-async` (httpc): one
  client for every API, retries as Google's libraries
  do (rate limits whatever the method, transport errors and 5xx for
  idempotent requests, `Retry-After` and `RetryInfo`), clients with other
  headers, timeouts and response hooks (`Client.with_`), conditional
  requests, logs with secrets
  redacted (a URL's user and password too). With httpc, `run` asks for
  compressed responses and decodes them;
  downloads get the bytes as sent, so that ranges and checksums hold, as
  with the other backends. `Gcloud_runtime.Retry`, `Log`, `Cache`, `Config` and the
  other runner settings are openapi-gen's `Openapi_runner`'s, aliased.
  With `Logs` at `Debug`, the runners' own messages carry no tokens or
  bodies, nor does httpc, which keeps the `tls` library's `tls.tracing`
  source above `Debug` over TLS (the gRPC runners included).
- Application default credentials (`Gcloud_auth`, written once over the
  runners): user credentials, the metadata server, service-account keys
  (`gcloud-auth-service-account`: the key, RSA of 2048 bits at least,
  read and the JWTs signed by openapi-gen's `openapi-jwt`; the JWTs written by `Openapi_oauth2.Jwt`,
  whose `signer` the `~signer_of_pem` functions give), impersonation,
  workload identity
  federation (file and URL sources), federated users; ID tokens; quota
  project, project id and universe domain as Google's libraries find
  them; credential files checked before use (universe, URLs, plain
  `http`). Domain-wide delegation (`~subject`, with explicit `~scopes`):
  with a key, or keyless through IAM Credentials' `signJwt`. An
  `impersonated_service_account` file's own scopes come after the
  caller's with `Auth.of_file`, before them with `Auth.default`, as in
  google-auth.
- Credentials renewed per attempt (openapi-gen's credentials providers,
  `Auth.credentials_provider`): each attempt of a request, retries included, takes
  the token from the cache, so that a retry after a backoff or the next
  page of a list carries a valid token; a request refused with 401 is
  sent once more at once with a new token, whatever its method, without
  counting as a retry, one renewal however many requests were refused
  with the same token (a late 401 keeps the token renewed since).
  Session URIs elsewhere than the API's host get neither token nor quota
  project. `Gcloud_runtime.runner_auth ?quota_project`.
- Error messages are plain text on one line: those built from a JSON
  error (a response, a stream's element, an operation's result or
  metadata that does not decode, a credential file or token response
  that is not JSON, a body that does not encode) give jsont's message
  then the path to the value, as `(at [1].error.errors[0])`
  (`Gcloud_runtime.json_error`), never the ANSI escapes that jsont adds
  when `TERM` is set, nor its `File "-":` lines.
- A user's consent for a program with its own OAuth client, for Gmail,
  Drive, Sheets and the other Workspace APIs, on openapi-gen's
  `openapi-oauth2` (the web flow with PKCE) and
  `openapi-oauth2-loopback` (the listener on 127.0.0.1, which began as
  gcloud's own, and ignores requests without the session's `state`, so
  that a web page cannot end the sign-in): `Gcloud_oauth` (`gcloud.oauth`: the client file read as
  untrusted, with the clock of the flows, `?now`; Google's endpoints,
  `params` with `access_type=offline`, `grant` with the refresh token
  required, the errors as gcloud's, with the endpoint that answered),
  the runners' `Oauth`, an `Openapi_oauth2.S` (`Openapi_oauth2.Make`
  over their token client, `Gcloud_oauth.Token_runner`: the code
  exchanged once, through `http`'s log and timeouts; a refresh of
  `Oauth.credentials` goes on when the request that started it is
  cancelled), `Auth.of_grant`,
  and `gcloud-auth-consent` (native: the `authorized_user` file saved
  with mode 0600, `open_browser` for Google's authorization page only);
  who consented (the ID token's claims
  with `openid email`, read and checked by `Openapi_oauth2.Id_token`:
  Google's issuer, the audience and `azp`, the expiry) checked against
  the `login_hint`
  (`Gcloud_oauth.check_login_hint`); the secrets in no error, printer or
  log event.
  Before the first release, gcloud had its own flow and listener
  (`Gcloud_auth.Consent`'s session, `Auth.exchange_code`,
  `Gcloud_auth_consent.authorize`), replaced by openapi-gen's so that
  every SDK built on it signs users in the same way.
- `Gcloud_runtime.with_fields` and `Page.with_fields`: partial responses
  (`fields`), the next page token kept for lists. Bytes the API documents
  as base64url (Gmail's `raw`) are sent in that alphabet.
- Media (`Gcloud_media`): simple, multipart and resumable uploads,
  resumable from another process; streamed downloads with ranges, resumed
  after a broken transfer; CRC32C checked both ways. A resumable upload's
  retries and a download's are made by openapi-gen's
  `Openapi_runner.Retry_loop`, the policy's `max_elapsed` bounding those
  of each chunk of the upload, and those of the download, started again
  once bytes arrive.
- Client headers: the runners' `Client.make`, `of_credentials` and
  `default` take `?headers` (openapi-gen's client headers), sent with
  every request of the client: calls, pages, the polls of operations,
  media requests, those to a session URI included; they replace the
  operation's headers of the same names (its `x-goog-api-version`, those
  of `Gcloud_runtime.with_headers`), and those of `Client.with_ ~headers`
  replace them. Not credentials: `Authorization`, `x-goog-api-key` and
  `x-goog-user-project` among them fail with `Invalid_argument`
  (`Gcloud_runtime.client_headers`), since client headers also go to
  session URIs on other hosts, with `~credentials:false`, and unchecked
  over plain `http`; not sent to token endpoints.
- A response body read as it comes: `with_response_body` in the three
  runners and in `Gcloud_runtime.RUNNER` (so in their `Runner` and the
  service layers' runner signatures), the request sent as `run` sends it
  (endpoint, universe domain, credentials, a 401 renewing a provider's
  token), one attempt, a 2xx response's status, headers and a reader of
  its body given to a callback (other statuses fail before it), for
  server-sent events and the like. Media's downloads use it:
  `Gcloud_media.RUNNER` is `Gcloud_runtime.RUNNER` with `retry_policy`
  and `exchange` (its `with_body` is gone).
- `Client.retry_policy` in the three runners: the client's `~retry`, for
  code that retries what `with_response_body` sends once.
- `stream_with client decoder op` in the three runners: openapi-gen's (in
  `CALLS`) on `run`'s requests, with the client's settings. A
  response read as it comes, cut into items by a decoder
  (`Openapi_runner.Stream`: server-sent events, JSON Lines, or the
  caller's), each given to `~on_item`, then the decoder's result;
  `~whole` for an answer that is not an event stream. Retries until the
  first item: within each attempt, the body is read until the decoder
  gives one, and a failure before it (a body broken off, an error event
  the decoder raises) is retried as the client's verdict says, not by
  default.
  After it, a body broken off is a transport error, and the decoder's
  `finish` is not called; raising from `on_item`, or cancelling the Lwt
  promise or the Eio fiber, closes the connection; the client's timeout
  bounds each wait for the body, a whole answer under `~whole` included (not
  the time `on_item` takes, unless `~count_pauses:true`), `?deadline`
  the whole call; failures are `Gcloud_runtime.Error`, as `run`'s.
- `with_stream client decoder op f` in the three runners: openapi-gen's
  (in `CALLS`) on `run`'s requests, with `stream_with`'s options. The same items, read as `f` wants them: `f` gets a `reader`
  (openapi-gen's type, re-exported) whose `next ()` gives the next item,
  `None` at the end, and whose `result ()` is the decoder's once the end
  has come. `f` is called once the first item or the end has come, after
  the retries; the connection is closed once `f` is done, read to the end
  or not (a `next` still waiting then gives `None`); a failure of `next`
  is `Gcloud_runtime.Error`, and the same at each later call. The
  client's timeout bounds each wait for the body within `next`, a whole answer under
  `~whole` included, not `f`'s time between two reads; with
  `~count_pauses:true`, that time counts too.
- A client's `verdict` (`Client.with_ ~verdict`): openapi-gen's, which
  decides how the client's calls retry a failure. It gets openapi-gen's error and the verdict of
  `Gcloud_runtime.retry_rules` (the server's delay included), and its
  answer is the verdict applied: such as a `503` of a `POST` retried with
  `Retry { delay; safe = true }`, or `Fail` for no retry. The client's
  retry policy still bounds the retries.
- `?deadline` on `stream_with` and on the runners' `with_response_body`:
  a time limit for the whole call, in seconds (its retries, the wait for
  the response, the body), none by default. Once it passes, no retry
  starts, no more items are given, the connection is closed, and the call
  fails with `Other (Deadline _)` (openapi-gen's `Openapi_runner.Deadline`):
  not a `Transport` error as an idle timeout or a connection broken off,
  and never retried. Lwt and Eio cancel an `on_item` that waits; Async
  fails once it returns. A response that came in time fails as usual.
- The calling form of every SDK built on openapi-gen, its `CALLS` and
  `PAGES` signatures, which `test/io` checks the three runners against
  with gcloud's client and pages: `run client op`, `fold_pages client f
  acc op`, `fold_pages_until client f acc op` (whose `f` returns
  `` `Continue acc `` or `` `Stop acc ``), `all client op` and `items
  client op`, with the client's settings, the page functions on each
  page's request (idempotent unless the operation says). `Client.with_
  c` is `c` with other settings: `?timeout`, `?retry`, `?headers`,
  `?follow_redirects`, `?credentials` (`~credentials:false`: neither
  token, API key nor quota project, no token fetched, plain `http` as
  without credentials), `?on_response`, `?on_retry` (before each retry: the attempt
  that failed, the delay, openapi-gen's error) and `?verdict`; it shares
  the credentials, cache and connections of `c`. Whether a request may be
  sent again is the operation's: `Gcloud_runtime.with_idempotent`.
  `poll client ready op` is openapi-gen's `poll` (in `CALLS` too) on
  `run`'s requests, with `?deadline`, `?min_timeout`, `?backoff` and
  `?first` (an answer in hand), errors as `run`'s and
  `Operation_timeout` at the deadline. The Eio connection context is made
  by `Gcloud_eio.make` (was `Gcloud_eio.conn`), as openapi-eio's.
- `gcloud-async` is over openapi-async, a dune virtual library whose
  default backend is httpc.
- `GCLOUD_LOG=trace` logs each API request with its body and the
  response's (openapi-gen's `trace` level): for debugging only, since
  they hold the application's data. Secret operations (openapi-gen's
  `Openapi_runtime.op.secret`) are logged without their bodies, whatever
  the logger, `GCLOUD_LOG=trace` or a `~log` of one's own: every request
  of the token clients (the runners' `http`: token endpoints, the
  metadata server, IAM Credentials as a credentials source), so that no
  client secret, assertion or token reaches a log, and the generated
  operations whose bodies hold secrets or credentials (above).

### Since openapi-gen `48d60e9`

openapi-gen's runners at `1e42113` hold a call's settings in the client
(openapi-gen `1f24e43`), and gcloud's runners and service layers follow:

- A call's options are gone from `run`, `fold_pages`, `all`, `items`,
  `poll`, `stream_with`, `with_stream`, `with_response_body`
  (`?deadline` stays) and the `Runner` modules (`Gcloud_runtime.RUNNER`,
  whose `run` takes the client and the operation, and which has
  `Client.with_`): a client with other settings replaces them, and
  `Gcloud_runtime.with_idempotent` replaces `~idempotent`. Before and
  after:

  ```ocaml
  (* Before *)
  Gcloud_lwt.run ~timeout:5. ~idempotent:true ~headers client op
  (* After *)
  Gcloud_lwt.run
    (Gcloud_lwt.Client.with_ ~timeout:5. ~headers client)
    (Gcloud_runtime.with_idempotent true op)
  ```

- `bound` and its record type are gone, as openapi-gen's.
- `Gcloud_runtime.http_request` (`Openapi_runner.http_request`), the
  request of a token client's `send`, has a field `secret` (openapi-gen
  `28e4458`): a request built as a record sets it. The runners' `http`
  sends every request as a secret operation, whatever the field.
- `Client.with_ ~headers` are client headers: `Authorization`,
  `x-goog-api-key` and `x-goog-user-project` fail with
  `Invalid_argument`, where a call's `~headers` took them. A request
  with credentials of its own goes on a client of
  `Client.with_ ~credentials:false`, with them in the operation's
  headers (`Gcloud_runtime.with_headers`).
- The requests of pages are idempotent unless the operation says
  otherwise (`Gcloud_runtime.with_idempotent false`).
- `Operation.run_and_wait` has no `?timeout`; `Media.download`,
  `download_into`, `download_string` and `Gcloud_media.download_to` have
  no `?retry` nor `?timeout` (the client's); `Gcloud_media.RUNNER`'s
  `exchange` takes the client and the operation. `Media.upload`'s
  `?idempotent` stays: the media request is built from the upload.
- Service layers: `Gcloud_pubsub.pull`, `Gcloud_vertexai`'s
  `count_tokens`, `embed` and `embed_texts` have no `?timeout` (the
  client's); `Gcloud_storage.RUNNER`'s `run` takes no options. The
  generations' `?timeout` (`generate`, the streams, `send` and the like),
  BigQuery's `query ~timeout` (the server's wait), Storage's
  `signed_url ~headers` (signed headers) and the gRPC deadlines stay.
- An Async program links `openapi-async-curl`.
- openapi-runtime depends on navette-kit, which is not on opam: pin it
  as version 0.1 at `vendor/NAVETTE_VERSION`'s commit (README,
  "Install").
- From openapi-gen: `fold_pages_until`; a redirect from `https` to
  `http`, or of a request with a body to another origin, fails with a
  `Redirected` error; header names must be tokens and values free of
  control characters but tab; the `trace` log level; generated codecs
  built at first use.

### Since openapi-gen `1e42113`

openapi-gen `c075ac3` makes httpc
([ocaml-sdks/navette](https://github.com/ocaml-sdks/navette)) the HTTP
client of its native runners: one pool of connections, kept and reused,
over HTTP/1.1 or HTTP/2, through the proxies of the environment, with
TLS from ocaml-tls.

- `gcloud-lwt` and `gcloud-async`: a program that links no backend gets
  httpc's (`Openapi_lwt_navette.set_client` and
  `Openapi_async_navette.set_client`, in `openapi-lwt.navette` and
  `openapi-async.navette`, give it a client of the program's). The curl,
  cohttp and `fetch` backends are still there, linked instead; gcloud's
  own tests, checks and examples link them as before.
- `gcloud-eio` sends its requests with httpc's Eio driver, in place of
  cohttp-eio and a connection per request. `Gcloud_eio.make` takes a
  switch, which owns the connections, and an httpc configuration:
  `make ?authenticator ?config ~sw ~net ~clock ()`. It raises `Failure`,
  not `Invalid_argument`, when the system's CA certificates cannot be
  read. `Openapi_eio.of_httpc` and `Openapi_eio.http` convert between a
  connection context and an httpc client. Before and after:

  ```ocaml
  (* Before *)
  let conn = Gcloud_eio.make ~net:env#net ~clock:env#clock () in
  (* After *)
  Eio.Switch.run @@ fun sw ->
  let conn = Gcloud_eio.make ~sw ~net:env#net ~clock:env#clock () in
  ```

- With Eio, when the body of `with_response_body` or `with_stream` stops
  moving for the client's timeout (the server stalls or the reader
  pauses), or its deadline passes, the body is aborted and the next read
  raises the timeout or `Other (Deadline _)`, rather than the callback
  being cancelled; a media download resumes then, from the bytes it has. Eio's `run`,
  `fold_pages`, `all` and `items` ask for compressed responses.
- With `Logs` at `Debug` over TLS, `tls.tracing` hex-dumps the decrypted
  records, tokens and bodies included, with Lwt and Async too when they
  use httpc ([Tokens in logs](doc/authentication.md#tokens-in-logs)).
- `gcloud-lwt`, `gcloud-eio` and `gcloud-async` depend on navette's
  packages, which are not on opam: pin the seven of them as version 0.1
  at `vendor/NAVETTE_VERSION`'s commit (README, "Install"); `gcloud-eio`
  depends on `openapi-navette` too.

### Since openapi-gen `c075ac3`

- httpc sends every request of gcloud's own programs: the tests, checks
  and examples no longer link `openapi-lwt-curl` or `openapi-async-curl`,
  the opam files no longer list them as test dependencies, and CI no
  longer installs libcurl. The Lwt and Async offline tests give httpc a
  client without TLS nor proxy (`test/offline_http`). The guides
  describe httpc's settings ([Getting
  started](doc/getting-started.md#the-http-client)): the CA certificates
  of `ca-certs`, read at the first request with Lwt and Async; the
  proxies of the environment; plain `http` to this machine and
  link-local addresses only, whatever `~allow_http` says; unsent
  requests retried whatever their method.
- `Gcloud_runtime.quiet_tls_tracing ()`, to call after `Logs.set_level`,
  sets the `tls.tracing` source to `Info`; `gcloud` depends on `logs`.
- openapi-gen `6500e74`: with Eio, `on_response` and the log get a
  redirect's response too; a JavaScript program that links openapi-lwt's
  native backend instead of `openapi-lwt-js` stops at startup with a
  message saying so.

### Since openapi-gen `6500e74`

openapi-gen `f022f7c` and navette `45a2d97`:

- Plain `http` is decided by each client, with the runners' rule
  ([Plain http](doc/getting-started.md#plain-http)): without
  `~allow_http:true`, an `http` URL, the first or a redirect's, may only
  name this machine or its local link (`localhost`, loopback and
  link-local addresses, names not resolved), else the request fails with
  a `Transport` error before it is sent. Credentials still go over plain
  `http` only to this machine (`Invalid_argument` otherwise). gcloud's
  `~allow_http` (`Client.make`, `of_credentials`, `default`) now passes
  to the runner too, so that `~allow_http:true` reaches an emulator on
  another host, with or without credentials; without it, an anonymous
  client is refused there too. The httpc clients that the runners make
  send plain `http` to any host; a client given with `set_client` or
  `Gcloud_eio.make ~config` keeps its own `cleartext`.
- The credentials' requests to the metadata server
  (`metadata.google.internal`, `GCE_METADATA_HOST`, `GCE_METADATA_IP`)
  and to an external account's `credential_source.url` may use plain
  `http` to any host; token endpoints, a service-account key's
  `token_uri` among them, only to this machine and its local link.
  `Gcloud_auth.http`'s `send` takes `?allow_http`, and `make_http`'s
  `run` gets it.
- `Gcloud_pubsub_*.emulator_client` allows plain `http`, so that
  `PUBSUB_EMULATOR_HOST` may name another host.
- httpc reads the system's CA certificates at the first `https`
  connection, the directories of `SSL_CERT_DIR` too; `Gcloud_eio.make`
  no longer raises `Failure` when they cannot be read: `https` requests
  fail with a `Transport` error instead.

### Since openapi-gen `f022f7c`

openapi-gen `4c3388b` and navette `3dbb69b`:

- A connection that does not open within httpc's `connect_timeout` (20 s
  by default) fails its REST requests with a `Transport` error,
  "timeout while connecting", as not sent, so that the runners retry
  them as such; it is the attempt's `timeout` only if the attempt's own
  time ran out.
- A gRPC channel takes a connect timeout from httpc's typed event: its
  `Connect_failed` event, its last error and its calls' statuses say "no
  connection within N s", with what the connection was doing (", during
  the TLS handshake", ", at the proxy", ", waiting for the server's HTTP/2
  settings"). A call whose deadline passes while its connection opens
  still ends with `DEADLINE_EXCEEDED`.

### Since openapi-gen `4c3388b`

openapi-gen `8e77fde` (navette `3dbb69b`):

- A request that never left this machine (its connection refused or not
  opened in time, an HTTP/2 stream refused unread) fails with
  `Other (Not_sent _)`, openapi-gen's new error, printed "transport
  error, not sent: ...", rather than a `Transport` error. httpc, the
  runners' default HTTP client, tells these failures apart; with the
  libcurl, cohttp and `fetch` backends they stay `Transport` errors. The
  runners retry such a request whatever its method, as before.
  `Gcloud_runtime.failure_verdict` gives it `Retry { safe = true }`:
  Vertex AI's generations, which are not sent again after a transport
  error, send it again as the client's policy allows, and media uploads
  and downloads retry it as before. Code that matches every case of
  `Openapi_runner.error` needs one for it.
- `Gcloud_runtime.RUNNER.protect` takes its arguments as openapi-gen's
  `Openapi_runner.IO.protect` does, `protect f ~finally`, and the
  runners' is openapi-gen's. A `finally` that raises makes its own
  exception the result: Eio's wrapped it in `Fun.Finally_raised`, and
  Async's combined it with `f`'s failure. With Async, `finally` runs as
  soon as `f`'s result is determined, rather than in a job of its own. A
  module of that type made elsewhere, such as a test's runner, needs the
  new order.
- `Gcloud_auth.IO`'s waiter shielded from cancellation (`Lwt.protected`,
  the identity elsewhere) is named `protected`: `protect` is
  `Openapi_runner.IO`'s, which the runners' `Io` modules
  (`Gcloud_lwt.Io`...) now give.
- The runners' `Client.with_`, and `Gcloud_runtime.RUNNER`'s, take
  `?base_url`, as openapi-gen's: the requests go there in place of their
  operations' endpoints, with the client's credentials and its check of
  plain `http`.
- `Gcloud_oauth.Token_runner` has `with_`, as `Openapi_runner.RUNNER`
  now asks: another timeout, other headers, or the attempts of a retry
  policy; `Invalid_argument` with a base URL or a redirect setting.

### Since openapi-gen `8e77fde`

openapi-gen `47cd1e6`: its runtime and runners are `8e77fde`'s; it adds
an executable, `openapi-gen-guide`, which converts a Markdown guide to
an odoc page. gcloud's odoc pages of the guides are made by it, the same
as before.

### Since openapi-gen `47cd1e6`

openapi-gen `93ebd63`:

- With Lwt and Async, httpc, their default HTTP client, times each
  attempt, as with Eio: an attempt whose timeout runs out before its
  request went out (its connection still opening, waiting for the
  server's HTTP/2 settings, or waiting for a place in the pool) fails
  with `Other (Not_sent "timed out after Ns")` rather than
  `Other (Transport "timed out after Ns")`, on the three runners. The
  runners retry it whatever its method, as the client's policy allows: a
  POST whose connection does not open in time takes up to
  `max_retries + 1` timeouts before it fails, where it took one.
  `Gcloud_runtime.failure_verdict` gives it `Retry { safe = true }`:
  Vertex AI's generations send it again, and media uploads and downloads
  retry it as before; the token client's `send` (`Gcloud_auth.S.http`)
  adds "(the request was not sent)" to its message, and the metadata
  server's probe (`detect`) still answers false. An attempt that runs
  out after its request went out is a `Transport` error, as are those of
  the libcurl, cohttp and `fetch` backends. openapi-lwt's and
  openapi-async's own timer ends an attempt half a second after its
  timeout if httpc has not.
- openapi-oauth2's credentials providers (`Oauth.credentials`,
  `grant_credentials`, `jwt_credentials` of `Gcloud_lwt`, `Gcloud_eio` and
  `Gcloud_async`) keep sending a token that is still valid when its
  renewal fails, and try again after `?cooldown` (30 s); a renewal that
  fails with no token to send fails the requests that waited for it. A
  token response whose `expires_in` is negative or not a number is
  refused (`Invalid`). `Oauth.revoke` revokes a token (RFC 7009) at a
  client's `revocation_endpoint`; `Gcloud_oauth.oauth_client` has
  Google's (`Gcloud_oauth.revocation_endpoint`), so that
  `Gcloud_lwt.Oauth.revoke` and the others sign a user out.
  `Openapi_oauth2.Make` takes a runner with promises and `run`
  only (`Openapi_oauth2.RUNNER`); `Gcloud_oauth.Token_runner` is still an
  `Openapi_runner.RUNNER`.

### Since openapi-gen `93ebd63`

openapi-gen `3c92d47`:

- openapi-oauth2's credentials providers (`Oauth.credentials`,
  `grant_credentials`, `jwt_credentials` of `Gcloud_lwt`, `Gcloud_eio`
  and `Gcloud_async`) take a renewal that gives a token already expired,
  or that raises an exception, for a failed one: a valid token is kept
  for the cooldown, and otherwise the request and those that waited for
  the renewal fail. They take `?error`, the exception of a renewal's
  failure, and match a refused request's headers on the token's own
  only. They are made of `Openapi_oauth2.Make`'s `Cache`, a token cache
  generic in its error type, and openapi-lwt, openapi-eio and
  openapi-async have a `Lock` for `Make`.
- `Gcloud_auth.S.credentials` caches its token with that `Cache`, over
  the runner's I/O, with gcloud's errors, clock, margin (225 s) and
  cooldown (15 s). It behaves as before, but for a refresh that gives a
  token already expired: a failed refresh, which keeps the current token
  for the cooldown while it is valid, where it was an error at each call,
  each asking the provider again. `Gcloud_auth.IO.with_lock` is a lock
  for every runner (`Openapi_lwt.Lock`, `Openapi_eio.Lock`,
  `Openapi_async.Lock`), where Lwt's and Async's did nothing: an `IO` of a
  program's own needs a real one.
- The runners' `Oauth` take openapi-gen's `Lock`s; with Lwt, a request
  cancelled while its refresh runs returns at once, where it waited for
  the refresh.

### Since openapi-gen `3c92d47`

openapi-gen `4b72210` and navette `9abaee9`:

- navette's packages and libraries `httpc`, `httpd`, `httpc-session` and
  `httpd-router` are now `navette-httpc`, `navette-httpd`,
  `navette-httpc-session` and `navette-httpd-router` (the modules keep
  their names: `Httpc`, `Httpd`...). gcloud's opam files, dune files, pin
  scripts and CI pins use the new names: a program that names `httpc` in
  its dune file names `navette-httpc` now.

- httpc keeps ocaml-tls's Logs source `tls.tracing`, which logs the
  decrypted TLS records (tokens and bodies included) at debug level,
  above debug, even after `Logs.set_level (Some Debug)`, unless its
  client's config says `tls_tracing = true`. Tests check it with Logs at
  Debug for each runner's REST requests and the gRPC runners' calls,
  over TLS to servers whose engine logs: no `tls.tracing` message, and
  neither the token nor the bodies in any message.
  `Gcloud_runtime.quiet_tls_tracing` is for Lwt's cohttp backend only,
  whose TLS (conduit-lwt-unix with `tls-lwt`) httpc does not drive, as a
  test shows; the guides and examples no longer call it otherwise.
  `gcloud-lwt`'s tests ask for `tls-lwt`.
- httpc's timeout errors name the limit that ran out as well as the
  phase: a REST `Transport` or `Not_sent` message from httpc ends with
  it, as in "timeout while connecting (connect_timeout)". The gRPC
  client takes a request's connect timeout from that limit
  (`connect_timeout`); a timeout of httpc's other than that one, which
  the channel does not set, gives httpc's message alone.
- The runners take an attempt's timeout from httpc's limit, rather than
  guessing from the elapsed time whether the attempt's own time or the
  client's `connect_timeout` ran out; a REST request that cannot get a
  connection in time is still `Not_sent`. With Eio, downloads and
  streams (`with_response_body`, the media downloads, `with_stream`,
  `stream_with`) pass the attempt's timeout as httpc's `start_timeout`
  too, so that their wait for a connection ends with the attempt's
  timeout rather than with `connect_timeout` (20 s), as `Not_sent`. The
  runners' streamed upload, which gcloud does not use (`Gcloud_media`
  sends each chunk from memory through `exchange`), does the same.
- navette asks for tls 2.1.5, x509 1.2.0 and eio 1.1 or later, and so do
  gcloud's packages.
- `Gcloud_auth.S.credentials` caches its token with
  `Openapi_oauth2.Cache`, which needs the I/O and a lock only, and
  converts its clock and expiries with `Openapi_oauth2.time_of_seconds`;
  it behaves as before.

### Since openapi-gen `4b72210`

openapi-gen `43b41c0` (navette stays at `9abaee9`), which removes
openapi-lwt's cohttp backend, `openapi-lwt-cohttp`, and says in
`Openapi_oauth2.LOCK`'s documentation that a renewal cancelled with a
`protect` that does nothing also loses a refresh token that the renewal
function keeps itself:

- gcloud no longer tests nor documents openapi-lwt's cohttp backend
  (`openapi-lwt-cohttp`): its backends are httpc natively, with Lwt, Eio
  and Async, and `fetch` under js_of_ocaml (`openapi-lwt-js`).
  openapi-lwt stays a virtual library, so that a program may still link
  another backend. The tests that linked cohttp are gone
  (`test_logs_cohttp`, `test_media_cohttp`, `test_loop_cohttp`,
  `test_tls_tracing_cohttp`), and so are the test dependencies they
  brought (`openapi-lwt-cohttp`, `tls-lwt`, `conduit-lwt-unix`) and
  their pins. The Logging reporter's loop test runs with every source
  kept and a transport source logging the token within each request, as
  cohttp's IO did, over Lwt's httpc backend.
  `Gcloud_runtime.quiet_tls_tracing`, which only that backend needed, is
  removed, and `gcloud` no longer depends on `logs`.
  `Gcloud_logging_logs.is_transport` no longer counts the `cohttp` and
  `conduit` sources among the transport's.
- The Firestore and Datastore guides and Eio interfaces say that, with
  Eio, a transaction's rollback never returns if the switch given to
  `Gcloud_eio.make` is cancelled during the transaction (httpc's Eio
  driver stops its connections and timers with it), and to make the
  client on a switch that outlives the work.

### Since openapi-gen `43b41c0`

openapi-gen `462fc4b` and navette `6ec2264`:

- httpc's Eio driver keeps a request made under `Eio.Cancel.protect`
  going once the switch of its client is cancelled: the request goes on
  to its end or its timeouts, and the switch ends after it. Requests not
  protected still stop at once. The scope of `Httpc_eio.Make_runner`
  holds the switch's background fibres (`tasks`) instead of the switch;
  gcloud builds no such scope itself.
- With Eio, a token renewal of `Gcloud_auth.S.credentials` is no longer
  cancelled with the request that runs it: it completes and its token is
  saved, so that a refresh token that the server replaced is kept and
  the new access token serves the next caller, as with Lwt. The
  cancelled request returns when the renewal ends: with gcloud's
  providers, each token request makes at most 3 attempts (5 to the
  metadata server) of 60 s each by default, with at most 60 s between
  them, the switch of the connection context cancelled or not.
  `Gcloud_auth.IO` has the runner's lock, `module Lock :
  Openapi_oauth2.LOCK` (openapi-gen's `Openapi_lwt.Lock`,
  `Openapi_eio.Lock`, `Openapi_async.Lock`), instead of `protected`,
  `mutex` and `with_lock`.
- With Eio, a transaction's rollback (Firestore, Datastore) is sent, and
  goes on to its end or its 10 s timeout, when the switch given to
  `Gcloud_eio.make` is cancelled during the transaction, and the switch
  ends after it: the guides and Eio interfaces say so, instead of asking
  for a client on a switch that outlives the work.
- gcloud-grpc-eio runs a call's request, its reads and its deadline in
  background fibres of `navette-eio.tasks` instead of daemon fibres of
  the channel's switch: a call made under `Eio.Cancel.protect` goes on to
  its end or its deadline when the switch is cancelled, and the switch
  ends after it, instead of never returning. gcloud-grpc-eio depends on
  `navette-eio.tasks`.

### Since openapi-gen `462fc4b`

openapi-gen `af37b2f` and navette `bc2b46c`:

- navette's `Navette_eio_tasks` (`navette-eio.tasks`), which
  gcloud-grpc-eio uses, is public; its `fork` does nothing on a switch
  that is ending or has ended, and `try_fork` says so.
- httpc: time limits fixed (the read timeout; a start timeout with no
  queue timeout), no new attempt once a client is closed, an Eio client
  closed with its switch (TLS's `close_notify` sent first), name lookups
  ending when their connection is cancelled; the Async driver's
  finalizers kept per concurrent branch. httpd's HTTP/1.1 refusals and
  `Multipart.parse` (no space before a header's colon) fixed.
- gcloud-grpc-eio: a call started on a channel whose switch has ended
  raises `Invalid_argument` at once, instead of waiting for ever (the
  runner starts its fibres with `Navette_eio_tasks.try_fork`). The
  client takes back what it set up for a call when its runner's `spawn`
  or `timer` raises (`Gcloud_grpc.Client.RUNNER` says they may): no
  attempt stays in the channel, which `Channel.shutdown` would wait for.

### Since openapi-gen `af37b2f`

openapi-gen `52d87a0` and navette `ecd7af0`:

- httpc: requests made before a client is closed go on, even when they
  wait for a connection or are sent again. With Eio, a request made in a
  release function of the switch given to `Gcloud_eio.make`, on a
  client without a connection, fails with a transport error (`Transport`,
  "the client is closed") instead of waiting for ever; so does one made
  once that switch has ended. `Gcloud_eio.make`'s documentation says so.

### Since openapi-gen `52d87a0`

openapi-gen `beb5578` (navette stays at `ecd7af0`):

- The runners no longer retry a request that httpc reports as not sent
  and not worth sending again (a closed client, an invalid URL or
  request, an abort): it fails at once with a `Transport` error, its
  message unchanged, whatever its method and the retry policy. A `GET`
  on a `Gcloud_eio` context whose switch has ended no longer waits for
  the policy's backoff. `Gcloud_runtime.failure_verdict` cannot tell
  such an error from another transport error, so `Gcloud_media`'s
  downloads and resumable uploads' chunks, which retry by themselves,
  still retry it (TODO).

### Since openapi-gen `beb5578`

openapi-gen `1c7efe7` (navette stays at `ecd7af0`):

- A request that httpc did not send and cannot send (a closed client,
  an invalid URL or request, an abort, `https` on a client without TLS)
  fails with `Other (Unsendable m)`, openapi-gen's new error, printed
  "cannot be sent: m", instead of a `Transport` error; the runners never
  retry it. The libcurl and `fetch` backends still give `Transport`.
  gcloud's credentials give it as `Unreachable`, its message ending
  "(the request cannot be sent)", and `Gcloud_storage.status` as no
  status.
- `Gcloud_runtime.failure_verdict` gives `Fail` for `Unsendable`: the
  loops that retry by themselves stop at once. `Gcloud_media`'s
  downloads and resumable uploads' chunks on a client that is closed
  fail at once, whatever the retry policy (they waited for its backoff);
  Vertex AI's generations are not sent again. The guides (Generated
  APIs) and the interfaces (`Gcloud_runtime.error`, `failure_verdict`,
  `Gcloud_eio.make`) name the error.

### Since navette `ecd7af0`

navette `d46cc04` (openapi-gen stays at `1c7efe7`):

- With ocaml-tls over HTTP/1.1, or through an `https://` proxy, a
  response that says `Connection: close` is read to its end: the client
  ended TLS once it had the headers and dropped what had not arrived of
  the body, the request then failing with "the connection closed", or a
  body with neither a length nor chunks taken for whole although cut.
  HTTP/2 and plain connections were not affected.
- httpc's configuration has `address_family` (`` `Any `` by default,
  `` `Ipv4 `` or `` `Ipv6 ``), to use only one kind of address.

### The token requests' client

- `Gcloud_auth.S.http`'s `send` returns the runner's error,
  `(Gcloud_runtime.raw, Openapi_runner.error) result`, instead of a
  message: `Ok` for any response, whatever its status, as before;
  `Error` with `Transport`, `Not_sent`, `Unsendable`, `Runtime` or
  `Deadline` when none came. It takes `?idempotent` (default `true`):
  with `~idempotent:false`, the request is sent again only after
  `Not_sent`, within its attempts, never after a response (a 429
  included) or a transport error. `make_http`'s `run` gets
  `~verdict`, to give the runner's `Client.with_` (`None` for an
  idempotent request). A URL that is not an absolute http(s) one gives
  `Unsendable`. The credentials' errors are unchanged (`Unreachable`,
  the same messages), but for such a URL, whose message now ends "(the
  request cannot be sent)".
- A program that builds its own `http` record: its `send` takes
  `?idempotent` (a wrapper passes it on: `fun ?timeout ?attempts
  ?idempotent ?allow_http r -> h.send ?timeout ?attempts ?idempotent
  ?allow_http r`), and answers `Error e` with the runner's error rather
  than `Error message` (`Openapi_runner.pp_error` prints it); its
  `make_http`'s `run` takes `~verdict` (`R.Client.with_ ?verdict`). Code
  that reads `send`'s result matches `Error e` instead of `Error m`.
- `Gcloud_oauth.Token_runner` (the runners' `Oauth`) gives openapi-oauth2
  the client's error instead of a `Transport` error. A request that
  cannot be sent (`Unsendable`, such as on a closed `Gcloud_eio`
  context) ends the device flow's polling at once; it polled on, twice
  as slowly, until the code expired. The requests that may not be sent
  twice (the code exchange, `refresh` without `~retry:true`, the device
  flow's) are sent again when httpc did not send them (`Not_sent`: a
  refused connection, a connect timeout), within the client's attempts
  (3 by default, `with_ ~retry`'s policy); they had one attempt. They
  are still never sent again after a response or a transport error.

### Service layers

- `gcloud-services` (functors over a runner) and their instances
  `gcloud-services-lwt`, `-eio`, `-async`: Cloud Storage (streams,
  preconditions, resumable sessions, V4 signed URLs with a key or IAM,
  hashed with openapi-runtime's `Openapi_runtime.Sha256`),
  Pub/Sub (a batching publisher with ordering keys, a subscriber loop with
  flow control and lease extension), Secret Manager (regional secrets,
  checksums), BigQuery (queries with parameters into typed rows, datasets
  and tables, loads, jobs), Cloud Logging (a batching writer, structured
  logs on stdout, a `Logs` reporter, the monitored resource detected),
  Firestore in Native mode (documents with checked ids and typed values,
  decoders, writes with preconditions, masks and transforms, queries with
  cursors and `limit_to_last`, paging by cursor, aggregations, batched
  writes, transactions retried after `ABORTED` and rolled back after any
  failure or a cancellation; no real-time listeners), Datastore
  (Firestore in Datastore mode: checked keys in partitions, typed values
  and unindexed properties, decoders, lookups by 1,000 with deferred keys
  asked again, mutations with conditions, masks and transforms, atomic
  or not, allocated and reserved ids, queries a batch at a time with
  cursors, offsets and limits, GQL with bindings, aggregations,
  transactions as Firestore's, each ended by a commit even without
  mutations; the routing header a named database requires, which the
  generated operations do not send). In both, a transaction's handle
  raises `Invalid_argument` once its body has returned, and the rollback
  after a failure is one attempt of at most 10 s. Firestore completes a
  query's orders with its inequality fields as the server does, so that
  paging and document cursors follow the server's order; project ids
  are checked. Datastore's `run_gql` binds values by default
  (`allow_literals` false).
- Vertex AI (`gcloud-services.vertexai`, `Gcloud_vertexai`, and its
  instances `gcloud-services-{lwt,eio,async}.vertexai`): Gemini models in
  a project and location (the location's endpoint; a region the
  document does not list yet on `L-aiplatform`, any other location
  refused by `model`), `generate` (system
  instruction, generation settings, JSON mode with a schema, tools and
  function declarations, safety) with accessors on the response; streams
  over `alt=sse` read as they come (an `Lwt_stream.t`, an Eio `Seq.t`,
  memoised, an Async pipe, a fold), an event with empty or blank data
  (a keep-alive) skipped, an error event an `Api` error, a failure final, an event at most 16 MiB, the transfer released on an
  early stop, an exception or a cancellation; a generation's timeout
  (600 s by default, per call `?timeout`: the whole answer, or each read
  of a stream), and its retries only when the server did not do the
  work (429, a rate limit's 403, 503, 408; not after a transport error,
  a timeout or another 5xx: each attempt is billed), a stream's before
  its first chunk only, with the client's policy, its `max_elapsed`
  included (an attempt's timeout cut to what is left of it); the
  streams read with openapi-gen's `Openapi_runner.Stream_reader` and
  `Stream.sse`, the retries made by its `Openapi_runner.Retry_loop`;
  conversations keeping the model's turns as
  the JSON received (thought signatures and unknown parts sent back
  unchanged; saved and restored as JSON), a streamed turn recorded once
  its finish reason was read, released however an exchange ends
  (cancellation included); a function-calling loop
  (handlers by name, a bound on rounds, a handler's `Error` sent to the
  model, answers kept and sent again on resume without running their
  handlers again, a turn of answers recorded once accepted); `count_tokens`;
  embeddings by `embedContent` and by `predict`. No 403 is retried but a
  rate limit's (the "eligible paid billing account" refusal of new paid
  accounts documented). `Gcloud_runtime.RUNNER` has `protect`, and
  `with_response_body` an `?on_response`; `Gcloud_runtime.failure_verdict`
  is the retry classification, shared with media (a 503's `Retry-After`
  read there too). Over the twelve methods of
  `aiplatform:v1` it uses, generated into `gcloud-services.vertexai.api`
  (`Gcloud_vertexai.Api`) from the Discovery document pruned to them
  (`gen/subsets`, `gen/methods`; `gcloud-gen --methods`).
- Ids and names checked before any request: no `/` in an id, no `.` or
  `..` segment in a name (Pub/Sub, Secret Manager, Logging), object names
  by Storage's rules.
- The Logging writer never feeds on its own requests (their log messages
  and `on_error`'s are dropped), the reporter leaves out the HTTP stacks'
  `Debug` and `Info` messages, entries are made valid UTF-8, a filter
  stays one group under `~since`/`~until`; `flush` (Logging, Pub/Sub)
  waits for what was pending at the call only. BigQuery `load` reads a
  job back after a 409 only when the job id is its own.

### gRPC

- `gcloud-grpc`: gRPC for the methods Google serves only over gRPC,
  over httpc's HTTP/2: status codes and the status a call ends with, as
  `Gcloud_runtime.Error` (the server's as `Api`, its
  `grpc-status-details-bin` decoded as REST errors' details); message
  framing with a maximum size per call; metadata (`-bin` values,
  reserved names refused); `grpc-timeout`; Google's request headers
  (`x-goog-request-params`, `x-goog-api-client`, the quota project,
  `authorization` never indexed by HPACK); TLS by ocaml-tls through
  httpc (system CA certificates, SNI, ALPN `h2` required); back-pressure
  (a call reads only while its queue has room, so that flow control
  holds the server back; the connection's window, 2^31 - 1 bytes, so
  that a call whose messages are not taken does not hold back the
  others) and sends complete once written; typed method descriptors by
  kind; the client (`Client.Make`) written once over a small runner
  signature and httpc's driver for that runner: channels (an httpc
  client each, one connection at a time per host, reopened with backoff
  after GOAWAY or a failure, `MAX_CONCURRENT_STREAMS` respected,
  keepalive, a PING after calls cancelled or timed out before their
  response, graceful shutdown), deadlines, cancellation, credentials per
  call, refused streams sent again, credentials over plain HTTP/2 only
  to this machine unless `~allow_http:true`; a channel's events
  (`on_event`: connections ready or failed, each GOAWAY with its code
  and debug data, connections closed and why, keepalive PINGs and their
  round trips), its connections not closed yet, its counters
  (`Channel.stats`) and each call's (`Call.stats`). A reset stream or a
  lost connection is seen when the call reads that far; a dead
  connection is not noticed while the only call open has a full queue.
- `gcloud-grpc-lwt`, `gcloud-grpc-eio`, `gcloud-grpc-async`: the client
  with each runner, its httpc driver and its credentials; a cancelled
  promise (Lwt) or fibre (Eio) cancels its call, a switch owns an Eio
  channel. `Gcloud_pubsub_grpc_lwt.emulator_channel` (and Eio's,
  Async's): a channel to the emulator of `PUBSUB_EMULATOR_HOST`.
- `gcloud-proto-pubsub`: Pub/Sub's protobuf messages generated by
  ocaml-protoc-plugin from googleapis (`gen/gen-proto.sh`, the output
  committed), and a typed descriptor of each method.
- Checked live on Pub/Sub with the three runners (`checks/grpc`):
  unary calls, and `StreamingPull` (receive, acknowledge, half-close,
  cancellation, deadline, `NOT_FOUND`); calls cancelled before their
  response, alone and in bursts (`checks/grpc/cancel`).
- `gcloud-services-grpc` (`gcloud-services-grpc.pubsub`,
  `Gcloud_pubsub_grpc`): Pub/Sub's streaming subscriber over
  `StreamingPull`, written once over `Gcloud_grpc.Client.S` and a small
  runner signature, with instances in `gcloud-services-grpc-lwt`, `-eio`
  and `-async`. One or several streams with a stable client id,
  heartbeats, reopening with backoff on the statuses Google's clients
  retry (the others stop the subscriber with their error); leases
  extended from the 99th percentile of processing times, up to a
  maximum, the streams' ack deadline following it (with their next
  request); acks and nacks batched on the streams, by unary calls while
  none is open and again when one ends; with exactly-once delivery, acks,
  nacks and lease extensions by unary calls, each ack's outcome from the
  answer of its `Acknowledge`;
  flow control asked of the server and enforced by reading no further;
  ordering keys one message at a time; a handler form and a pull form;
  a graceful stop (`stop`; Lwt and Eio: `subscribe`, stopped by a
  cancellation; Eio: also a subscriber in a switch, ended at once with
  it); events and stats as the REST subscriber's. Tested offline on
  a virtual clock against Pub/Sub in memory over the fake gRPC server,
  with each runner over TLS, and live with the three runners
  (`checks/grpc/subscriber`).
- `gcloud-proto-bigquery-storage`: the messages of
  `google.cloud.bigquery.storage.v1` (the Read and Write APIs) and a
  typed descriptor of each method (`Rpc.Big_query_read`,
  `Rpc.Big_query_write`), generated by `gen/gen-proto.sh`, which
  generates every gRPC API's package in one run.
- `gcloud-bigquery-storage` (`Gcloud_bigquery_storage`), with
  instances in `gcloud-bigquery-storage-lwt`, `-eio` and `-async`: the
  BigQuery Storage Read API, in packages of their own, so that the other
  gRPC layers need neither avro-simple nor zarith. Read sessions (`create_session`: selected
  fields, row restriction, snapshot, sample, streams, billing project;
  retried after `UNAVAILABLE` and `DEADLINE_EXCEEDED`), `split_stream`;
  a reader of a session's streams in parallel, one `ReadRows` call each,
  handing out their blocks as they come, with back-pressure (one block
  held per stream, one message queued: memory bounded per stream,
  whatever the table's size); each stream resumed at the offset of the
  rows received, so that no row is lost or repeated, after the statuses
  Google's clients resume on (`UNAVAILABLE`, `UNKNOWN`, `INTERNAL` of a
  broken stream, `RESOURCE_EXHAUSTED` with `RetryInfo`, its delay
  respected), with the service configuration's backoff, for at most
  `retry_for` without a row; events and stats; `fold_blocks` and
  `fold_rows`, which close the reader when left early (an exception;
  Lwt: a cancelled promise; Eio: a cancelled fibre), and Async's `rows`,
  a pipe whose closing stops the read. Avro rows decoded by
  [avro-simple](https://github.com/tmcgilchrist/avro-simple) (from the
  fork `ocaml-sdks/avro-simple`, which builds on OCaml 4.14, pinned by
  `dev/avro-simple-pin.sh`) into `Gcloud_bigquery`'s rows, the values
  `tabledata.list` gives (checked live, every type, row by row), after
  checking them against the schema (malformed rows are an error, never
  an exception or an allocation larger than the block); Arrow blocks
  handed out undecoded. Tested offline on a virtual clock against a fake
  Read API over the fake gRPC server, with each runner over TLS, and
  live with the three runners (`checks/grpc/bigquery`).
- A soak check (`checks/grpc/soak`, not run by CI): Pub/Sub's
  subscriber and BigQuery Storage's reader for 75 minutes with each
  runner, the connections' events, the streams' ends, the tokens, memory
  and descriptors logged (`dev/README.md`).
- `gcloud-services.bigquery`: `Schema.of_avro` (the columns of
  BigQuery's Avro schema of rows), `Value.of_string` (a scalar from its
  text), `Row.of_list`.

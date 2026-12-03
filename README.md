# gcloud: Google APIs from OCaml

Bindings to Google APIs generated from their Discovery documents, with
`openapi-gen`'s generator, runtime and runners
(`github.com/vouillon/openapi-gen`, `~/tmp/openapi-gen`), at the commit of
its `main` in `vendor/OPENAPI_GEN_VERSION`. Phases 0
to 2 of `PLAN.md` (one thin slice, the generator on every Discovery
document, application default credentials) and the first half of Phase 3
(pages, long-running operations, errors and retries), with media upload and
download. Decisions and open problems: `dev/notes/phase0.md`, `phase1.md`,
`auth.md`, `phase3.md`, `media.md`, `port.md` (the move to `openapi-gen`);
sizes: `dev/notes/size.md`.

## What exists

- `gen/`: the generator.
  - `src/discovery.ml`: Discovery documents rewritten into the OpenAPI form
    the generator reads, with `x-google-*` extensions.
  - `src/profile_google.ml`: the generator profile for Google APIs.
  - `src/main.ml`: `gcloud-gen`, one library per API version: a module
    per schema (`Gcloud_storage_v1.Bucket`) and per resource, nested as
    the resources are (`Gcloud_pubsub_v1.Projects.Topics`).
  - `spec/`: the Discovery documents generated from, pinned to a commit of
    `googleapis/discovery-artifact-manager` (`spec/VERSION`). `apis` lists
    the API versions generated; `pages.json` the items member of the
    paginated methods the generator's rule does not resolve;
    `annotations/` the result types of long-running operations
    (`dev/tools/lro_annotations.py`) and the proto3 presence of members
    (`dev/tools/presence_annotations.py`), from the protos.
  - `test/`: the generator on a synthetic Discovery document.
- `api/<api>/<version>/`: the generated libraries (committed), e.g.
  `gcloud-api.storage.v1` (`Gcloud_storage_v1.Objects.list`): 12 API
  versions (`gen/apis`), Compute's included. Every Discovery document
  generates (`dev/notes/phase1.md`). Operations perform no I/O: they
  return a `Gcloud_runtime.op`.
- `runtime/`: `Gcloud_runtime` (`gcloud.runtime`: credentials, Google's
  errors, time types, and `Gcloud_runtime.Api`, the API the runners are
  instantiated with), and the runners `Gcloud_lwt`, `Gcloud_eio` and
  `Gcloud_async` (`gcloud-lwt`, `gcloud-eio`, `gcloud-async`), thin
  layers over `Openapi_lwt.Make (Gcloud_runtime.Api)` and the like.
  - `auth/`: `Gcloud_auth` (`gcloud.auth`), application default
    credentials, written once over the runners' I/O.
  - `auth/service_account/`: RS256 for service-account keys
    (`gcloud-auth-service-account`: mirage-crypto-pk, x509).
  - `media/`: `Gcloud_media` (`gcloud.media`), media uploads and
    downloads: what generated code describes, and the protocols, written
    once over a runner (each runner's `Media` module).
- `test/`: `Gcloud_runtime` offline (errors and their details,
  credentials, URLs); `test/auth/`: credentials against a local fake of
  the token endpoints, metadata server, IAM Credentials and STS;
  `test/io/`: pages, operations and retries against a local fake of the
  APIs; `test/media/`: uploads and downloads against a local fake of Cloud
  Storage's media endpoints, with faults; each with Lwt, Eio and Async.
- `checks/live/`: anonymous live checks (Discovery API, a public bucket).
- `checks/live_api/`: live checks with credentials, creating and deleting
  `gcloud-ocaml-check-*` resources in `GCLOUD_CHECK_PROJECT` (Pub/Sub,
  Secret Manager, Storage, Cloud Run, Logging read only, presence,
  errors).
- `checks/media/`: live uploads and downloads with credentials, in a
  `gcloud-ocaml-check-media-*` bucket of `GCLOUD_CHECK_PROJECT`, deleted at
  the end.
- `checks/auth/`: which application default credentials this machine has.
- `checks/js/`: a js_of_ocaml smoke test (`node
  _build/default/checks/js/smoke.bc.js`: a public bucket, anonymously,
  with `openapi-lwt-js`'s fetch), and `gzip.bc.js` (live, with
  credentials: a gzip object downloaded with fetch, in a
  `gcloud-ocaml-check-js-*` bucket of `GCLOUD_CHECK_PROJECT`).
- `vendor/openapi-gen`: a symlink to a checkout of `openapi-gen`
  (`~/tmp/openapi-gen-gcloud`, detached at `vendor/OPENAPI_GEN_VERSION`,
  `f7cace6`: upstream `main`, pushed, CI green), built as a vendored
  directory (only what is used). From fresh clones of both repositories,
  side by side, in this one:
  `git -C ../openapi-gen checkout --detach $(cat vendor/OPENAPI_GEN_VERSION) && ln -sfn "$(realpath ../openapi-gen)" vendor/openapi-gen`.

```ocaml
let client = Gcloud_lwt.Client.make Gcloud_runtime.Anonymous in
Gcloud_lwt.run client
  (Gcloud_storage_v1.Objects.list ~bucket:"gcp-public-data-landsat"
     ~max_results:3 ())
```

## Records

Members are `option`s, except in APIs with hand-written protos (7 of the
12: Pub/Sub, Secret Manager, Run, IAM, IAM Credentials, Resource Manager,
Logging), where a member matched to a proto3 field without presence (a
plain scalar, enum, list or map) is a plain value: absent from JSON is its
zero value (`""`, `0`, `false`, `[]`, an empty map, the enum's first
constructor, usually `*_UNSPECIFIED`), and the zero value is not sent
(PLAN 6.6, `dev/notes/presence-impl.md`). `make` takes every member as an
optional argument. To set a plain member to zero in an update, name it in
`updateMask`. A response trimmed by `fields`, a view or a read mask reads
as zero where a member is left out.

```ocaml
let topic = Gcloud_pubsub_v1.Topic.make ~name:"projects/p/topics/t" () in
(* topic.labels : string Gcloud_runtime.String_map.t (empty),
   topic.message_retention_duration : Ptime.Span.t option (a Duration) *)
```

Formats (PLAN 6.7): `google-datetime` and `date-time` are `Ptime.t`,
`date` is `Ptime.date`, `google-duration` is `Ptime.Span.t` (`"3.5s"`),
`google-fieldmask` is a `string list` (`updateMask`), `int64` and
`uint64` are `int64`, `uint32` is `Gcloud_runtime.Uint32.t` for members
(`Gcloud_runtime.Uint32.of_int_exn 10`) and `int` for parameters
(`~max_results:10`, checked when the request is made),
`byte` is decoded bytes. Times, durations and masks
are always `option`s (no zero value); a malformed value fails decoding, and
a value read back is the same instant, not the same text
(`Gcloud_runtime.date_time`, `duration`, `field_mask` and their
`_of_string`, `_to_string`).

## Pages, operations, errors

- A paginated method returns a `('response, 'item) Gcloud_runtime.Page.t`:
  `run` gives one page (`items`, `next_page_token` and the whole
  `response`, e.g. Storage's `prefixes`); `Gcloud_lwt.fold_pages`, `all`
  and `items` (an `Lwt_seq.t`; a `Seq.t` with Eio, a pipe of results with
  Async) follow the page tokens, in the query or in the request body, and
  fail with `Page_cycle` on a token already sent. Compute's
  `aggregatedList` pages have the map's bindings as items (scope, scoped
  list).
- A method starting a long-running operation returns an
  `'a Gcloud_runtime.Operation.t`; `Gcloud_lwt.Operation.wait` polls it
  (the API's `operations.get`, backoff with jitter, a deadline) and
  returns its result: the resource where `gen/annotations` gives its type,
  `unit` for `google.protobuf.Empty`, JSON otherwise
  (`Gcloud_runtime.Operation.with_result` types it). Compute's operations
  are waited for with their `wait` method. `Operation.cancel` where the API
  can.
- A wait's deadline bounds it, Compute's blocking `wait` polls included.
- Errors are `Gcloud_runtime.Error`; `Gcloud_runtime.Details` reads the
  standard details (`ErrorInfo`, `RetryInfo`, `BadRequest`, ...). Rate
  limits (429, and a 403 whose older-form reason is `rateLimitExceeded`,
  `userRateLimitExceeded` or `apiLimitExceeded`) are retried whatever the
  method; any other 403 never; transport errors, 408 and
  5xx only if the request is idempotent by its HTTP method, unless
  `~idempotent:true`; the delay is `Retry-After`, else `RetryInfo`, else
  backoff (`Gcloud_runtime.retry_rules`; 409 is a conflict, not retried).
  `GCLOUD_LOG=debug` (or `info`) logs requests (or retries and failures)
  on stderr, API keys, session URIs and other secrets in URLs redacted
  (`Gcloud_runtime.log_redact`).

```ocaml
let* topics = Gcloud_lwt.all client (Topics.list ~project:"projects/p" ()) in
let* folder (* JSON: an RPC of storage.control.v2 *) =
  Gcloud_lwt.Operation.run_and_wait client
    (Gcloud_storage_v1.Folders.rename ~bucket ~source_folder:"a/"
       ~destination_folder:"b/" ())
in
```

## Endpoints, projects, requests

- Each library lists its API's endpoints (`Gcloud_secretmanager_v1.endpoints`,
  `endpoint "europe-west1"`, `locations`; `Gcloud_runtime.Endpoint`). The
  runners send a Secret Manager request naming a location
  (`projects/P/locations/L/...`) to that location's regional endpoint (the
  global one refuses it), and its other requests to the global endpoint;
  a client made with `~location:"europe-west1"` sends the requests of
  other APIs to their regional endpoint there, and refuses
  (`Invalid_argument`) requests of APIs that list none;
  `Gcloud_runtime.Endpoint.at` chooses one per operation (regional or
  locational). `~universe_domain` moves `*.googleapis.com` hosts to another
  universe. mTLS endpoints are not supported. Details and live answers:
  `dev/notes/generator-pass-2.md`.
- `Client.project` (the client's `~project`, else the credentials'
  project id: `GOOGLE_CLOUD_PROJECT`, a key's, gcloud's configuration, the
  metadata server; else the quota project): the service layers' default.
- Merge patches (Storage, Compute, BigQuery): `Gcloud_runtime.with_nulls
  [ [ "labels"; "env" ]; [ "lifecycle" ] ] (Buckets.patch ...)` sends those
  members as `null`, which removes them.
- `run ?headers ?on_response` per call; `Client.make ?cache` for
  conditional requests (`Openapi_runtime.Cache`).

```ocaml
let client = Gcloud_lwt.Client.of_credentials ~location:"europe-west1" creds in
Gcloud_lwt.run client (Gcloud_pubsub_v1.Projects.Topics.publish ~topic ~body ())
(* to https://pubsub.europe-west1.rep.googleapis.com/ *)
```

## Uploads and downloads

Media methods have a `_media` variant returning a `Gcloud_media.upload` or
`Gcloud_media.download`, run by each runner's `Media` module:

```ocaml
let* obj = Gcloud_lwt.Media.upload client
    (Gcloud_storage_v1.Objects.insert_media ~bucket ~name:"a.bin" ()) (String data) in
let* media, body = Gcloud_lwt.Media.download client
    (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:"a.bin" ())
```

Uploads choose simple, multipart or resumable uploads by size (the
metadata, if any, is the optional `body`). Resumable sessions recover from
failures from what the server has committed, and can be resumed by another
process from `Gcloud_media.session_uri`. Downloads stream (Lwt stream, Eio
flow, Async pipe), take ranges, and resume after a broken transfer (on the
same generation for Storage). CRC32C is checked both ways when the server
reports one. The variants' docs give the protocols, media types and
maximum size of each. In the 12 committed versions: Storage
`objects.insert` and `objects.get`, BigQuery `jobs.insert`, Cloud Run
`sourceUploads.upload`; details: `dev/notes/media.md`.

## Authentication

Application default credentials (ADC), as Google's libraries find them:
`GOOGLE_APPLICATION_CREDENTIALS`, then gcloud's
`application_default_credentials.json`, then the metadata server.
Supported files: `authorized_user`, `service_account` (with
`gcloud-auth-service-account`), `impersonated_service_account`,
`external_account` (file and URL subject tokens),
`external_account_authorized_user`. Tokens are cached, renewed 225 s
before expiry with one refresh in flight, and a request refused with 401
is retried once with a new token. The quota project (the file's
`quota_project_id`, `GOOGLE_CLOUD_QUOTA_PROJECT`) is sent as
`x-goog-user-project`. Off Google Cloud, finding no credentials takes
about 1 s (the metadata server probe); set `NO_GCE_CHECK=true` to skip it.
A credential file of another universe than the caller's
(`~universe_domain`, else `GOOGLE_CLOUD_UNIVERSE_DOMAIN`, else
`googleapis.com`) is refused (`Gcloud_auth.check_universe`). Federation
files (`external_account`, `external_account_authorized_user`) are refused
unless their STS and IAM Credentials URLs are Google's, and a subject
token URL is https or a metadata server's (`169.254.0.0/16`,
`fd00:ec2::254`, loopback) (`Gcloud_auth.check_urls`; `~trust_urls:true`
to skip): do not load such a file from a source you do not trust. Credentials are not sent over
plain `http` to another machine than this one (`~allow_http:true` to
allow): an emulator elsewhere normally takes an `Anonymous` client.

```ocaml
let* client =
  Gcloud_lwt.Client.default
    ~signer_of_pem:Gcloud_auth_service_account.signer (* keys only *) ()
in
Gcloud_lwt.run client (Gcloud_pubsub_v1.Projects.Topics.list ~project:"projects/p" ())
```

`Gcloud_lwt.Auth` (`Gcloud_eio.Auth`, ...) has the sources one by one
(metadata server, impersonation, ID tokens, STS) and
`Client.of_credentials`. Checked live with user credentials
(`checks/auth/live_lwt.exe`, `live_eio.exe`); details and sources:
`dev/notes/auth.md`.

## Packages

As `openapi-gen`'s (`dune-project`; the `openapi-*` packages are the
vendored ones):

| Package | Libraries | Depends on |
|---|---|---|
| `gcloud` | `gcloud.runtime`, `gcloud.auth`, `gcloud.media` | jsont, bytesrw, ptime, openapi-runtime |
| `gcloud-lwt` | `gcloud-lwt` | gcloud, openapi-runtime, openapi-lwt (link a backend: openapi-lwt-curl, openapi-lwt-cohttp, openapi-lwt-js), lwt |
| `gcloud-eio` | `gcloud-eio` | gcloud, openapi-runtime, openapi-eio, eio, x509 |
| `gcloud-async` | `gcloud-async` | gcloud, openapi-runtime, openapi-async, async_kernel, core |
| `gcloud-auth-service-account` | `gcloud-auth-service-account` | gcloud, mirage-crypto-pk, mirage-crypto-rng, x509 |
| `gcloud-api` | `gcloud-api.<api>.<version>` | gcloud, jsont, ptime |
| `gcloud-gen` | `gcloud-gen` (executable) | openapi-gen, yojson |

Tests are in the package of what they exercise: `test/auth` in
`gcloud-auth-service-account`, `gcloud-lwt` and `gcloud-eio`; `test/`,
`test/io` and `test/media` in `gcloud-api`; `gen/test` in `gcloud-gen`.

## Building and testing

```sh
dune build
dune test                                  # gen/test and test/
./_build/default/checks/live/live_lwt.exe  # network, no credentials
./_build/default/checks/live/live_eio.exe
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/live_api/live_lwt.exe  # creates and deletes
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/live_api/live_eio.exe  # resources in p
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/media/live_lwt.exe     # a bucket in p, ~4 MiB
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/media/live_eio.exe
./_build/default/checks/auth/auth_check.exe # prints the ADC source; no token
node _build/default/checks/js/smoke.bc.js   # js_of_ocaml, network, no credentials
```

## Regenerating

```sh
gen/gen-api.sh            # api/ from gen/spec/ (then git status: no change expected)
gen/update-spec.sh [REV]  # gen/spec/ from discovery-artifact-manager at REV, then gen-api.sh
```

To add an API version, add a line to `gen/apis`, then run
`gen/update-spec.sh` with the pinned commit (`gen/spec/VERSION`).
`dev/doccheck/doccheck.sh DISCOVERY.json...` runs odoc on the descriptions
of documents.

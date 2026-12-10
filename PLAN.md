# Plan: a comprehensive Google Cloud SDK for OCaml (draft, 2026-12-01)

Goal: every Google Cloud API callable from OCaml, with Lwt, Eio or Async, natively and from
js_of_ocaml/wasm_of_ocaml, with the runtime features production code expects: application default
credentials, retries, pagination, long-running operations, uploads and downloads.

This draft builds on two existing projects:

- `~/tmp/cloudflare`: the OpenAPI generator (`gen/src`, with API profiles), `Openapi_runtime`
  (operations as values, no I/O) and its runners (Lwt with curl, cohttp or `fetch`; Eio; Async).
- `~/sources/smaws` (`prototype/backends`): the credential design (providers written once over the
  runner, cached, one refresh in flight), retries, waiters, and the packaging analysis
  (`DECISIONS.md` §4).

## Status (2026-12-05)

| Phase | State |
|---|---|
| 0. Thin slice | done (`dev/notes/phase0.md`) |
| 1. Generator on every document | done: 523 of 523 documents generate and compile (`phase1.md`, `size.md`) |
| 2. Authentication | done; user credentials and impersonation checked live, the other sources offline (`auth.md`) |
| 3. Runtime features | done but mTLS; server streaming: SSE in the Vertex AI layer only (3.6) (`phase3.md`, `media.md`, `generator-pass-2.md`) |
| 4. Service layers | Storage, Pub/Sub, Secret Manager, BigQuery, Logging, Firestore (Native mode), Datastore, Vertex AI (Gemini: generation, SSE streaming, chat, functions, embeddings) done (`services-*.md`) |
| 5. Packaging, documentation, release | prepared on branch `release-prep`, not published (`dev/RELEASE.md`); generation-first since 2026-12-05 (6.4): 19 packages, the eight API packages the layers use |
| 6. gRPC | the client (`gcloud-grpc` and its Lwt, Eio and Async runners) and Pub/Sub's messages, checked live on Pub/Sub; no subscriber over `StreamingPull`, no other API's messages (`grpc.md`) |

Section 6 lists the decisions to make. Four of them shape everything else: the specification source
(6.1), how this project depends on the generator (6.2), which APIs are in scope (6.3) and packaging
(6.4). The phases below assume the recommendations.

## 1. Where we start

### Prior art in OCaml

| Package | Latest in opam | Relevance |
|---|---|---|
| `gapi-ocaml` | 0.4.9 (2026-03-25) | Maintained client for 17 Google APIs, mostly consumer ones (Calendar, Drive, Gmail, Sheets, Tasks…; BigQuery v2 is the only Cloud one), over curl, with OAuth and service-account modules. Its sources are not read yet (how the bindings are produced, the I/O model): to study before Phase 1. |
| `ocaml-protoc-plugin` | 6.3.0 (2026-09-28) | Maintained protobuf code generator: an option if we read the protos (6.1). |
| `grpc` | 0.2.0 (2023-10-25) | No release in three years: gRPC transport would be a project of its own (Phase 6). |

There is no `gcloud` package in opam.

### What Google publishes

Three descriptions of the same APIs exist:

1. **Discovery documents** (JSON, REST only), one per API version, served by
   `discovery.googleapis.com` and snapshotted in git by `googleapis/discovery-artifact-manager`
   (`discoveries/<api>.<version>.json`, 519 files, last commit 2026-12-01). The Go, Java, Python
   and PHP "API client libraries" are built from them.
2. **Protobuf definitions with HTTP annotations** (`googleapis/googleapis`: 7,522 `.proto` files,
   454 service configurations, 463 retry configurations). The Cloud Client Libraries are generated
   from them, and so is the Rust SDK (except Compute and DNS, from Discovery; it speaks HTTP/JSON
   by default). They carry more information (see 6.1 and `dev/notes/proto-annotations.md`).
3. **OpenAPI**: published for a few APIs only. Not a source for breadth.

### Measurements on the Discovery directory (fetched 2026-12-01)

The directory lists 528 documents for 316 APIs. Five fail to download (an HTML error page:
`contentwarehouse:v1`, `datalabeling:v1beta1`, `mybusinessqanda:v1`, `poly:v1`,
`rapidmigrationassessment:v1`), which leaves 523 documents, 311 of them preferred versions.

| | Preferred versions (311) | All versions (523) |
|---|---:|---:|
| Methods | 13,175 | 31,176 |
| Schemas | 27,510 | 59,168 |
| JSON size | 69 MB | 166 MB |

For scale: Cloudflare's specification has 3,686 operations, the AWS models 18,755.

- **Scope:** 200 of the 311 APIs accept the `cloud-platform` scope (10,480 methods). The other 111
  (2,695 methods) are mostly Workspace, Ads, YouTube and Android. This is a proxy, not a
  definition of "Cloud": `sts`, `cloudchannel` and `checks` are among the 111, and Places, Solar
  and Pollen among the 200.
- **Size:** the median API has 21 methods. The largest are `aiplatform:v1` (1,159 methods, 1,697
  schemas, 4.2 MB) and `compute:v1` (1,018 methods, 1,065 schemas, 6.4 MB).
- **Versions:** 135 APIs have several versions; for 25, the preferred one is an alpha or beta.
- **Resources nest**: methods sit 1 to 10 levels deep (`projects.locations.clusters.nodePools.get`),
  most at 1 to 4.
- **Paths:** 10,294 methods use reserved expansion (`v1/{+name}`): one parameter holds a whole
  resource name, with its slashes.
- **Pagination:** 2,499 methods take or return a page token.
  - The size parameter is `pageSize` for 2,060 and `maxResults` for 326.
  - Discovery does not say which member holds the items: 1,737 responses have exactly one array,
    731 have two (the items and `unreachable` for 663 of them), 18 have more, 13 have none.
  - 87 have no `pageToken` query parameter: 75 take it in the request body, 12 nowhere.
  - 14 have no `nextPageToken` in their response.
- **Long-running operations:** 3,033 methods return an operation.
  - 2,397 return the standard `Operation` (`done`, `response`, `metadata`, `error`), in 142 APIs.
    Discovery types `response` and `metadata` as untyped objects.
  - 627 return an older, API-specific operation with a `status` enum: Compute (517), Cloud SQL
    (52), GKE (48), Deployment Manager (7), DNS (3). Each is polled through its own methods.
  - 9 return unrelated types whose name ends in `Operation`.
- **Requiredness:** no schema declares `required` members. The signals are:
  - description prefixes (`Required.` 6,708 times, `Optional.` 13,007, `Output only.` 15,326);
  - `readOnly` (15,174 members);
  - in older APIs, `annotations.required` on a member: the methods that require it (158 members;
    Compute 54, Fitness 32, YouTube 19, Storage 14);
  - `default` (532 members).

  Parameters do declare `required`.
- **Unions:** Discovery has no notation for them (`variant` is never used): a proto `oneof` appears
  as sibling optional members. Since 2026-12-04 the generator makes them unions from the
  annotations (6.6, "Unions").
- **Formats:** `int32` (4,363), `google-datetime` (4,182), `int64` as a string (3,939), `double`
  (1,299), `float` (1,120), `google-duration` (707), `byte` (660), `google-fieldmask` (247),
  `uint64` as a string (232), `uint32` (137), `date-time` (109), `date` (19),
  `google.protobuf.Any` (5); 1,276 schemas of type `any`; 2,987 maps; 9,160 enums, all with
  `enumDescriptions`.
- **Media:** 54 methods upload (33 with the resumable protocol), 23 download.
- **Streaming:** 2 methods (AdMob reports). Server-streaming methods of Cloud APIs are not marked.
- **Partial updates:** 875 methods take an `updateMask`.
- **Endpoints:** 78 APIs list regional endpoints; 305 have an mTLS root URL.
- **Names:** 9,573 schema names carry a long prefix (`GoogleCloudAiplatformV1…`).
- **Parameters of every method** (311 APIs): `alt`, `fields`, `key`, `quotaUser`, `prettyPrint`,
  `oauth_token`; and for 304, `access_token`, `callback`, `$.xgafv`, `upload_protocol`
  (`uploadType`: 305).

Not in the directory at all: gRPC-only surfaces, e.g. the BigQuery Storage read and write APIs
(`google/cloud/bigquery/storage` exists in the protos only).

## 2. Architecture

```
discoveries/*.json (pinned) --+
overrides, LRO result types --+--> Discovery front end --> openapi-gen (normalise, emit)
                                   + Profile.google             |
                                                                v
   Gcloud_runtime (includes Openapi_runtime)        api/<api>/<version>/: generated, no I/O
   + auth (ADC), errors, LRO, media, endpoints                  |
                 |                                              |
                 +----------- runners: Lwt (curl, cohttp, fetch), Eio, Async
```

- **Generated code performs no I/O.** An operation is a value (`'a Openapi_runtime.op`), as today.
  Nothing generated is functorised.
- **Hosts.** Each API has its own root URL (`https://storage.googleapis.com/`), an upload path,
  and for 78 APIs regional endpoints, where `Openapi_runtime.op` has only a path and a runner's
  client one base URL. Generated operations therefore carry a service descriptor (root URL,
  service path, regional endpoint template, mTLS root), as smaws operations do, and the runner
  resolves the URL from it and the client's settings (location, universe domain, an override for
  emulators). One client then serves every API. Phase 0 needs this at once: `discovery` and
  `storage` are on different hosts. Done differently (2026-12-03): operations carry their root URL;
  each library registers its endpoints by root URL (`Gcloud_runtime.Endpoint`), which the
  runners look up.
- **A Discovery front end** rewrites a Discovery document into the OpenAPI form `normalise`
  already reads, as `openapi31.ml` does for 3.1. What OpenAPI cannot say travels in `x-google-*`
  extensions, read by `Profile.google`. The rewriting is mostly mechanical:
  - `$ref: "Name"` becomes `#/components/schemas/Name`; `type: any` becomes an untyped schema;
  - nested resources become groups; `parameterOrder` gives the order of positional arguments;
  - `request`/`response` become JSON bodies; media methods get a raw body as well.
- **Generator extensions** this needs (each also useful to other APIs):
  - groups nested as modules (`Projects.Locations.Clusters.get`), where groups are flat today;
  - path parameters with reserved expansion (`Openapi_runtime.path_reserved`: slashes kept);
  - `int64`/`uint64` read from and written as strings (the IR has `Int64`; the codec changes);
  - new primitives for timestamps, durations and field masks (see 6.7);
  - the items member of a paginated response, chosen by a rule with overrides;
  - a typed result for operations returning a long-running operation;
  - several versions of one API side by side.
- **`Gcloud_runtime`** includes `Openapi_runtime` and adds what is Google's:
  - **Errors:** `{error: {code, message, status, details}}`, with the typed details that matter
    (`ErrorInfo`, `RetryInfo`, `QuotaFailure`, `BadRequest`, `Help`), and the older
    `errors: [{domain, reason, message}]` form of Storage, Compute and BigQuery.
  - **Retries:** on 429, 503 and transport errors by default, honouring `RetryInfo` and
    `Retry-After`; only for idempotent methods unless asked.
  - **Client settings:** quota project (`x-goog-user-project`), API key, `x-goog-api-client`,
    the `fields` and `quotaUser` parameters, the universe domain, regional and mTLS endpoints.
  - **Long-running operations, media and pagination helpers** (Phase 3).
- **Authentication** follows smaws: providers are written once over the `IO` signature and an
  HTTP `send`, so every runner gets them; tokens are cached and renewed before expiry, with one
  refresh in flight. The runner interface gains a credential provider
  (`unit -> (header list, error) result Io.t`) next to today's static `Headers`, and retries once
  on 401 after a refresh.

## 3. Phases

Each phase ends with something checked. Counts are over the preferred versions unless said.

### Phase 0: one thin slice, end to end

1. Repository skeleton: dune project, pinned Discovery snapshot
   (`gen/spec/VERSION` = a commit of `discovery-artifact-manager`), `gen/update-spec.sh`, CI with
   the regeneration check, as in the Cloudflare project.
2. Depend on the generator and runtime as decided in 6.2.
3. A minimal Discovery front end and `Profile.google`, with per-operation hosts: enough for
   `discovery:v1` (2 methods, no authentication) and `storage:v1` (flat paths, old-style errors).
4. `Gcloud_runtime` with API-key and fixed-token authentication only
   (`gcloud auth print-access-token`).

**Acceptance:** `discovery.apis.list` decoded live with the Lwt and Eio runners; a bucket listing
with a token from the `gcloud` CLI; a generator test on a small synthetic Discovery document
(`gen/test` style: decode, encode, compare).

### Phase 1: the generator, to every document

1. Run the front end on all 523 documents; make every method generate, and list the skipped ones
   with reasons.
2. As soon as `compute:v1` and `aiplatform:v1` compile, measure compile time and installed size
   on them, then on everything: input to 6.4, which fixes the layout of generated code.
   (smaws: 727 MB installed for 169 services.)
3. Reserved-expansion paths, nested groups, `parameterOrder`.
4. Scalars and well-known types: string-encoded integers, `byte`, timestamps, durations, field
   masks, `google.protobuf.Any`, `Struct`/`Value` as JSON.
5. Member optionality and presence (6.6); enums with `Other`, using `enumDescriptions` and
   `enumDeprecated` in docs.
6. Names: strip the per-API schema prefixes; operation names from method ids; stability across
   spec updates measured with `dev/tools/api_diff`, as done for Cloudflare.
7. Docs: descriptions to odoc (Google's are Markdown-like, with `[links][refs]` and HTML); zero
   odoc warnings (`dev/doccheck`).
8. `gen/overrides.json` for corrections found against the live API.

**Acceptance:** all preferred versions generate and compile; the count of skipped methods is
published; the synthetic tests cover each Google-specific construct.

### Phase 2: authentication (application default credentials)

In this order, each usable on its own:

1. **User credentials** (`authorized_user`, what `gcloud auth application-default login` writes):
   refresh-token exchange. No cryptography needed.
2. **Metadata server** (Compute Engine, GKE, Cloud Run, Cloud Functions): tokens, project id,
   detection with a short timeout.
3. **Service-account keys:** a signed JWT (RS256) exchanged for a token, or self-signed. Needs an
   RSA signature and PKCS#8 parsing: `mirage-crypto-pk` and `x509` natively, Web Crypto under
   js_of_ocaml and wasm_of_ocaml (6.8).
4. **The default chain:** `GOOGLE_APPLICATION_CREDENTIALS`, then the well-known file
   (`~/.config/gcloud/application_default_credentials.json`), then the metadata server. Scopes
   default to `cloud-platform`; each method's own scopes are in its documentation.
5. **Impersonation** (`impersonated_service_account`, through `iamcredentials`), and **ID tokens**
   (Cloud Run, IAP).
6. **Workload identity federation** (`external_account`): file, URL and executable sources, then
   the AWS source, which signs with SigV4 (smaws has it).
7. Quota project and universe domain from the credential file; `GOOGLE_CLOUD_PROJECT`,
   `GOOGLE_CLOUD_QUOTA_PROJECT`.

**Acceptance:** unit tests against a fake token server and metadata server, with every runner
(the `robust_check` pattern); concurrency test for the single refresh; live checks for 1 to 4.

### Phase 3: runtime features

1. **Pagination:** `fold_pages` and `all` over `pageToken`/`nextPageToken`; the 75 methods with
   the token in the body; `maxResults` and `pageSize`.
2. **Long-running operations** (the counterpart of smaws waiters):
   - `wait : client -> 'a Operation.t -> ('a, error) result io`, polling `operations.get` with
     backoff and a deadline, and `cancel`;
   - typed results, from the source chosen in 6.5;
   - the `status`-enum operations of Compute, Cloud SQL, GKE, Deployment Manager and DNS, each
     through its own `get`/`wait` methods (a small per-API table in the profile).
3. **Media:** simple and multipart uploads; resumable uploads (session, chunks, resuming after a
   failure), streamed from the runner's body type; downloads (`alt=media`), streamed, with ranges.
4. **Errors and retries** as described in section 2, with the fault-injection checks of
   `checks/robust_check`.
5. **Endpoints:** regional endpoints (78 APIs), mTLS (later, if asked), private universes.
   Done (2026-12-03, `dev/notes/generator-pass-2.md`): each library registers its document's
   endpoints (`Gcloud_runtime.Endpoint`), operations stay on their root URL and the runners
   resolve the endpoint: by the resource name's location for Secret Manager (checked live), the
   client's `~location` (strict), `Endpoint.at` per call; the universe domain rewrites
   `googleapis.com` hosts. mTLS: not done.
6. **Server streaming** over REST (`alt=sse`, e.g. Vertex AI's `streamGenerateContent`) with
   `Openapi_runtime.Sse`. To do: find which methods stream, since Discovery does not mark them.
   Without `alt=sse`, a server stream answers one JSON array of its responses: Firestore's four
   (`batchGet`, `runQuery`, `runAggregationQuery`, `executePipeline`) are annotated
   (`gen/annotations`, `streaming`) and return lists (2026-12-04, `services-firestore.md`), and
   so are AI Platform's four `streamGenerateContent` (`vertex.md`); the other 23 candidates of 9
   APIs are not annotated yet. Incremental reading: the runners' body hook (media's) is
   exported as `with_response_body`, in `Gcloud_runtime.RUNNER` too (`port.md`, "Client
   headers and the body reader"). The Vertex AI layer reads `streamGenerateContent` with
   `alt=sse` through it and `Openapi_runtime.Sse` (`services-vertexai.md`); the generated
   operations still read a stream whole.

**Acceptance:** each feature has an offline test against a local fake, and one live check
(read-only where possible): list all pages of something, create and wait for an operation,
upload and download an object larger than one chunk.

### Phase 4: hand-written layers for the main services

As `services/` in the Cloudflare project: a small interface per service over the generated API.
Candidates, in order: Cloud Storage (objects as streams, resumable uploads, signed URLs),
Pub/Sub (publish with batching, pull and acknowledge), Secret Manager, BigQuery (run a query, page
through rows, typed rows), Firestore/Datastore (value encoding), Cloud Logging (a `Logs`
reporter), Vertex AI (generation, streaming). Each with an emulator or live check (section 5).

### Phase 5: packaging, documentation, release

Prepared (2026-12-03, branch `release-prep`, nothing published): one opam
package per API (6.4), generated opam files with `pin-depends` on
openapi-gen's pinned commit, CI (`.github/workflows`: build and tests on
5.1 and 5.4, opam per package, the regeneration check, docs, the examples
outside the repository, lower bounds, js; weekly spec update; live checks
with Workload Identity Federation, written, disabled), the guides in
`doc/` (examples compiled), `examples/`, `CHANGES.md`, `dev/RELEASE.md`
(the steps and the open decisions). Before 0.1.0: the patch constructors
(6.6).

- Packages as decided in 6.4; versions and regeneration cadence (weekly spec update with an
  opened pull request, as the Cloudflare workflow does).
- Guides: getting started, authentication, pagination and operations, uploads, each service
  layer; the generated documentation.
- Examples that build outside the repository.

### Phase 6 (optional): what REST cannot do

gRPC-only and streaming surfaces: BigQuery Storage read and write, Pub/Sub `StreamingPull`,
Speech streaming, Firestore `Listen`, Spanner sessions at scale. This needs HTTP/2 and gRPC in
OCaml for each concurrency library, and protobuf code generation from `googleapis/googleapis`.
Not before the REST SDK is released; to be re-evaluated then.

## 4. Order and dependencies

- Phase 0 first, alone. Phases 1 and 2 are independent and can go in parallel.
- Phase 3 needs both. Long-running operations (3.2) depend on decision 6.5.
- Phase 4 can start for Storage as soon as media (3.3) works.
- The size measurement (Phase 1, step 2) comes early: it decides packaging, and packaging decides the
  directory layout of generated code.

## 5. Testing

There is no conformance suite like Smithy's protocol tests. Instead:

- **Generator tests:** synthetic Discovery documents, round trips through the generated codecs
  (`gen/test`).
- **Regeneration check** in CI: the committed output matches the pinned snapshot.
- **Decoding real responses:** the Discovery documents themselves and public data
  (public buckets and BigQuery datasets) need no project.
- **Emulators**, offline and free: Pub/Sub, Firestore, Datastore and Spanner (official, from the
  `gcloud` CLI), and `fake-gcs-server` for Storage. Spanner's, Firestore's and `fake-gcs-server` serve
  REST; Pub/Sub's and Datastore's are still to confirm. (Bigtable's emulator is of no use here: its data API is not in
  the directory.)
- **Fake servers** for authentication, retries, timeouts, resumable uploads and operations.
- **Live checks**, opt-in and read-only by default, in a dedicated project (6.9).
- **Cross-checking** request shapes against the Go client (`google-api-go-client`) for a sample
  of methods: same path, query and body for the same arguments.

## 6. Decisions to make

### 6.1 Specification source

- **(a) Discovery documents only.** One uniform JSON format; covers every REST API including
  Compute, Storage and BigQuery; close to OpenAPI, so the generator is reused almost as is.
  Missing: requiredness, unions, operation result types, retry settings, gRPC-only surfaces.
- **(b) Protos only**, as the Rust SDK does. They have `field_behavior` (required, output only),
  `oneof`, `operation_info` (the result and metadata types of an operation), resource names,
  method signatures and retry settings. Costs: a protobuf front end and the proto3 JSON mapping
  in the generator; only 179 of the 311 APIs have protos; and the main REST-first APIs are poorly
  served (Compute's protos are generated from its Discovery document, and Storage's
  `google/storage/v2` protos have no REST bindings).
- **(c) Discovery as the base, protos as an annotation source** where a matching proto exists:
  operation result types first, then `oneof` groups and required members, extracted once into a
  side file (`gen/annotations/<api>.json`) by a small tool, so that building the generator needs
  no protobuf toolchain.

Recommendation: (c), starting as (a). Phases 0 to 2 need nothing from the protos; the first
annotation needed is operation result types (6.5).

Measured since (`dev/notes/proto-annotations.md`): the protos' `REQUIRED` marking agrees 99.5%
with Discovery's `Required.` prefix, so it adds almost nothing; what they add is unions (187
`oneof` groups in 5 sample APIs), operation result types (6.5), and which methods stream (at
least 35, of which Discovery marks 2).

### 6.2 How this project depends on the generator and runners

Step 4 of the generator split (`dev/notes/generator-split.md`) is not done: the generator is a
private library (`cloudflare_gen`) of the Cloudflare repository, and the runners carry
Cloudflare's `auth` type and client.

- **(a) Do step 4 first:** `openapi-gen`, its runtime and the runners in their own repository;
  both projects depend on it. Cleanest; delays the start; fixes interfaces before Google's needs
  are known.
- **(b) Start inside the Cloudflare repository** (a `gcloud/` directory or a branch), and split
  both out together later. Fastest; mixes two projects in one history.
- **(c) A separate repository now, pinning the Cloudflare repository** (the generator library made
  public there; the runners used through `Headers` credentials plus the provider hook), with
  step 4 done once Google's requirements have shaped the interfaces.

Overtaken (2026-12-02): step 4 was done on 2026-12-01. The generator, runtime and runners are
now `github.com/ocaml-sdks/openapi-gen` (`~/tmp/openapi-gen`; packages `openapi-gen`,
`openapi-runtime`, `openapi-lwt` with its backends, `openapi-eio`, `openapi-async`), and the
Cloudflare bindings depend on it. This project still vendors a worktree of the Cloudflare
repository from before the split (`~/tmp/cloudflare-gcloud`, branch `gcloud-support`). To do: port
that branch's additions to a branch of `openapi-gen` and depend on that instead; the runners there
are functors over an `API` module (base URL, User-Agent, log names), which replaces what
`Gcloud_runtime` works around today.

Done (2026-12-02, `dev/notes/port.md`): `vendor/openapi-gen` is a worktree of `openapi-gen`
on a branch `gcloud-support` (based on its `main` at `28d2fc7`, dates included) that carries
one commit per addition Google needs (operations' own base URLs, reserved expansion, enum value
docs, responses written by a front end, zero-default members, a module header, 64-bit and
base64 codecs, the library mode's shared schemas as a library function). The runners are
`Openapi_*.Make (Gcloud_runtime.Api)`; `Gcloud_runtime` builds on `Openapi_runtime`'s errors,
credentials and retry rules. To do: get the branch upstream, then pin a release.

Done (2026-12-02, later): upstream merged the branch; `vendor/openapi-gen` is upstream `main`
at the commit in `vendor/OPENAPI_GEN_VERSION` (`92e35c2`), detached, with no fork
(`dev/notes/port.md`, "Upstream main, pinned"). Left: a release of openapi-gen to depend on.

Done (2026-12-03, Phase 5): the vendored symlink is no longer tracked
(an optional, git-ignored checkout); the opam files pin the commit of
`vendor/OPENAPI_GEN_VERSION` (`pin-depends`, written by
`dev/openapi-gen-pin.sh`), CI pins it from the file. Left: openapi-gen in
opam-repository, then the `pin-depends` go (`dev/RELEASE.md`).

Earlier recommendation: (c). Google is the "second API that needs the runners" the note was waiting for,
and its needs (credential providers, nested groups, new primitives, streamed uploads) should be
known before the shared packages are cut.

### 6.3 Scope

- **APIs:** Cloud only (about 200 APIs and 10,480 methods by the scope proxy; a curated list is
  needed), or everything in the directory (311, 13,175)? The generator will handle both; the
  question is what is tested, packaged and named. Whatever the answer, authentication needs `sts`
  and `iamcredentials`.
  Recommendation: generate everything from Phase 1 (it is the best test of the generator),
  release Cloud first, under a name that does not exclude the rest (`google-api-*` for generated
  code, `gcloud-*` for the Cloud layers?).
Done (2026-12-03): everything generates; 20 APIs are packaged (6.4), the
others are generated in users' projects; names `gcloud-api-<api>` for
generated packages, `gcloud-*` for the rest.
Decided (2026-12-04): the Workspace APIs stay in this project under the
same names (`gcloud-api-gmail`, `-sheets`, `-drive`, packaged; no rename,
no `google-api-*`); users' consent for them is `gcloud-auth-consent`
(`dev/notes/workspace.md`).
Decided (2026-12-05, 6.4): generation-first; the packaged APIs are only
those the service layers use, the Workspace APIs among the generated
ones (`gcloud-auth-consent` stays a package).

- **Versions:** preferred only, or every version (2.4 times the methods)? Recommendation: the
  preferred version of each API, plus named exceptions where a beta is what people use
  (`compute:beta`, `aiplatform:v1beta1`), with the layout allowing several versions from the start.

### 6.4 Packaging

smaws `DECISIONS.md` §4 applies unchanged: one package means compiling everything; one package per
API (311) is too many for opam-repository. Options: a package for each widely used API and
alphabetical groups or on-demand generation for the rest. To decide after the measurement of
Phase 1 (step 2). Whatever the split, one dune library per API version, as in the Cloudflare
project (`cloudflare-api.dns`).

Decided and done (2026-12-03, Phase 5; measured in `dev/notes/size.md`:
about 4.1 MB installed per API version, 1.3 GB for the 311 preferred ones):

- one opam package per packaged API, `gcloud-api-<api>`, with one library
  per version (`gcloud-api-storage.v1`), its stanza and opam file
  generated by `gen/gen-api.sh` from `gen/apis`; 20 APIs: the 12 the
  runtime, checks and layers use, and Firestore, Datastore, Cloud KMS,
  Cloud Tasks, Cloud Scheduler, Cloud Functions, Monitoring, Artifact
  Registry (the 20: 178 MB installed, 90 MB without Compute; all the
  packages 190 MB);
- on-demand generation for the rest: `gcloud-gen --dune-inc` (a dune rule
  in the user's project), with the pagination overrides and annotations
  of the 311 preferred versions installed with `gcloud-gen` (5.7 MB);
- lockstep versions, 0.1.0 first.

Recommended, not done: AI Platform, Cloud SQL Admin, GKE, Spanner, DNS,
Translation, Vision, Service Usage as packages once the repository's size
is decided (`dev/RELEASE.md`). Superseded on 2026-12-05 (below).

Decided (2026-12-05, the maintainer), and done: **generation-first, in
0.1.0**. Google publishes about 520 Discovery documents: there cannot be
an opam package per API, and a list of the "widely used" ones is
arbitrary and grows. The API packages are the eight the service layers
depend on (`gcloud-api-storage`, `-pubsub`, `-secretmanager`,
`-bigquery`, `-logging`, `-iamcredentials`, `-firestore`, `-datastore`;
Vertex AI's 12 methods are a subset inside `gcloud-services`); the 15
others packaged until then (Compute, Cloud Run, IAM, STS, Resource
Manager, Cloud KMS, Cloud Tasks, Cloud Scheduler, Cloud Functions,
Monitoring, Artifact Registry, Discovery, Gmail, Sheets, Drive) and every
other API are generated in the user's project by `gcloud-gen`, normally
the methods it calls from a pruned Discovery document, as one module
(`doc/generating.md`, `dev/notes/subset.md`); `gcloud-gen` ships the
annotations of all 311 preferred versions. 34 packages became 19. This
repository's tests, checks and guides' examples that call a dropped API
share a private library of its methods (`gen/subsets`, `test/apis/`),
and CI's `whole-apis` job generates and compiles the dropped APIs whole
(and AI Platform) to keep the generator tested on large APIs
(`dev/RELEASE.md`, decision 3).

### 6.5 Typed results for long-running operations

For the 2,397 methods returning the standard `Operation`:

- **(a) untyped:** `wait` returns JSON, and the user picks a codec;
- **(b) from the protos' `operation_info`**, extracted into an annotation file (6.1 c);
- **(c) by convention** (`Create`/`Update` return the resource named in the path), with overrides.

Recommendation: (b), with (a) as the fallback where no proto matches.

Measured since (`dev/notes/proto-annotations.md`): 438 of the 2,397 are the polling methods
themselves. Of the other 1,959, 1,427 (73%) match a proto method with `operation_info` by verb
and path; 351 of those return `Empty`. 532 do not match (251 in APIs without protos; BigQuery,
Cloud SQL and GKE have protos but no `operation_info`).

### 6.6 Member optionality and presence

Discovery marks nothing required, and the wire format (proto3 JSON) omits zero values. Options for
record members:

- **(a) all `option`:** exact, heavy to read (`Some` everywhere, `Option.value` on every read);
- **(b) zero values:** scalars, lists and maps are plain members, absent decodes to the zero value
  (the generator's lenient decoding already does this), messages are `option`. Sending a zero
  explicitly (clearing a member in an update) then needs another mechanism, as the Go client's
  `ForceSendFields`;
- **(c) (b) for members marked `Required.` or `Output only.`, `option` for the rest.** `make`
  keeps every argument optional, even for `Required.` members (they default to the zero value,
  which is not sent): the same type is the body of `create` and of a partial `patch`, so nothing
  can be mandatory at construction.

Related: the 875 methods with `updateMask` (a typed field mask, or helpers building one from the
members set), and APIs with merge-patch semantics (Storage, Compute), where `null` clears a member
(the generator's `'a option option` for types sent in requests).
Done (2026-12-03): merge patches send `null` with `Gcloud_runtime.with_nulls`, an operation
transformer (paths of members, map keys included), rather than through the types
(`dev/notes/generator-pass-2.md`); then by patch constructors (below), `with_nulls` staying as an
escape hatch.

Decided (2026-12-02), replacing the earlier recommendation of (c), which the measurements
contradict (`dev/notes/optionality.md`, `dev/notes/presence.md`): **the proto3 presence rule**.

- A member matched to a field of a hand-written proto follows that field's presence: a plain
  scalar, enum, list or map is a plain OCaml value (zero or empty when absent); an `optional`
  field, a message or a `oneof` member is an `option`.
- Timestamps, durations, field masks and wrapper types (`BoolValue`…) stay `option`.
- Everything else stays `option`: members without a matching proto field, and the REST-first APIs
  (Storage, Compute, BigQuery, Cloud SQL, GKE).
- The presence of each member comes from the annotation files extracted from the protos
  (`gen/annotations/`), as the operation result types do.

Condition, to check with the first authenticated live checks before changing the generator:
production servers omit zero-valued plain fields in responses, as proto3 JSON says.
Met (2026-12-02, `checks/live_api`, both runners): Pub/Sub, Secret Manager, Logging and Cloud Run
omit them, and accept requests without them. Implemented: `dev/notes/presence-impl.md`.

Decided (2026-12-03), done the same day (`dev/notes/patch-constructors.md`): PATCH bodies get a
generated patch constructor per schema used as one, with `?field:'a option` arguments (omitted:
left as is; `None`: set to `null`; `Some v`: set), map members taking optional values
(`?labels:string option String_map.t option`: one entry removed, or the map), nested objects their
own patch type, arrays the records; `patch_of ~before after` (an RFC 7396 diff); the PATCH methods
take that value as their body (replaced, no variant); the records for reading are unchanged;
`Gcloud_runtime.with_nulls` stays as an escape hatch. Which methods: a `PATCH` without field mask
whose body is an object, in an API of `Profile_google.merge_patch` (Storage, BigQuery, Compute,
Cloud SQL and the Apiary-era APIs documenting "patch semantics"; `gcloud-gen --merge-patch`): 580
methods of the 523 documents, 63 in `api/`. Field-mask methods are left alone: a mask derived from
the arguments cannot remove one map entry (`labels.KEY` is refused by Pub/Sub and Secret Manager,
live). Servers ignoring `null` for some scalars (Storage's `defaultEventBasedHold`, BigQuery's
`description`) stay a documented limit.

Known costs: with partial responses (`fields`, views) a plain member not returned reads as zero;
about 80 plain scalars document a non-zero server default; records of proto-backed and REST-first
APIs look different.

**Unions.** Decided (2026-12-04, the owner, relayed by openapi-gen's maintainer; the points not
answered as recommended, `dev/notes/oneof.md`), done the same day on branch `oneof-unions`: a
proto `oneof` group (the annotations' `oneof` class, synthetic proto3-optional oneofs excluded)
with two members or more in the document, all of the proto's alternatives (the annotations'
`oneofs` lists), is one record field named after the group, an option of an ordinary variant
declared with the record's type, a constructor per member (`x-oneof`, `x-oneof-null` for
`NullValue`: openapi-gen 0.1.0). Several members received: the first in the document's order is
kept (decided). Assumed (recommended, not answered): single-member and partial groups stay
options; the Secret Manager layer keeps `?ttl ?expire_time`, exclusive; `x-oneof-null`; the
annotation tool keeps back a union formed, dissolved, or losing or moving an alternative, and
writes an alternative added. Every annotated document gets them (no switch): 113 groups in 14 of
the packaged APIs, 1,129 over the 143 annotated documents.

### 6.7 Time, 64-bit integers, bytes

Decided (2026-12-02): `ptime`.
- `google-datetime` and `date-time`: `Ptime.t` (RFC 3339, nanoseconds kept).
- `google-duration`: `Ptime.Span.t` (`"3.5s"` on the wire).
- `date`: `Ptime.date`. `google-fieldmask`: `string list`.
- `int64`/`uint64`: `int64`; `byte`: decoded bytes (done in Phase 1).
- Through the profile's `formats` hook; the codecs are written as a module that can move to
  `openapi-runtime`, since `openapi-gen`'s default profile may map `date-time` to `Ptime.t` too
  (leaning, not decided).
- A malformed value fails decoding. Re-encoding gives the same instant, not the same bytes.

Done (`dev/notes/port.md`): `date-time` and `date` are `openapi-runtime`'s `date_time` and
`date` (its default profile maps them); `google-datetime`, `google-duration`, `google-fieldmask`,
`int64`, `uint64` and `byte` are protojson-jsont's codecs, named in `Gcloud_runtime`
(`timestamp`, `duration`, `field_mask`, `int64_string`, `uint64_string`, `base64`); these
members are `option`s (no zero value), `updateMask` a `string list`.

The questions as first asked:

- `google-datetime`: `Ptime.t` (a dependency), or a string with conversion functions?
- `google-duration`: `Ptime.Span.t`, or seconds as a float, or the string?
- `int64` and `uint64`: `int64` (`uint64` values above `Int64.max_int` wrap), or `int` on 64-bit
  platforms only? wasm_of_ocaml and js_of_ocaml have 31- and 32-bit `int`
  (`dev/notes/wasm-integers.md`): `int64` is the portable choice.
- `byte`: decoded to a `string` of bytes (recommended) or left as base64.

### 6.8 Dependencies for service-account keys

RSA signing and PKCS#8 parsing need `mirage-crypto-pk` and `x509`, or bindings to OpenSSL
(`ssl`); there is no light alternative. Recommendation: a
separate library (`gcloud-auth.service-account`) so that programs using only the metadata server
or user credentials do not link them; Web Crypto in the JavaScript backends.

### 6.9 Live testing

Is there a Google Cloud project (and a budget) for live checks, and should CI run them with
workload identity federation from GitHub Actions (no stored key)? Written (2026-12-03):
`.github/workflows/live.yml`, manual and disabled until a pool, provider and service account
are set up (its header); not run. Until then, Phases 0 to 3 can be
checked with user credentials on a personal project, emulators and fakes.

### 6.10 Smaller questions

- **Batch requests** (`batchPath`, in all 311 documents): not planned; HTTP/2 or concurrency does
  the same job. Confirm. A design and an estimate (about 4 days), for Gmail's sake:
  `dev/notes/workspace.md` (2026-12-04).
- **`fields` (partial responses):** conflicts with typed decoding of required members; with
  lenient decoding it works. Expose it as a client or per-call setting? Done per operation
  (2026-12-04): `Gcloud_runtime.with_fields`, and `Page.with_fields` keeping `nextPageToken`.
- **OCaml version:** decided 2026-12-03, as upstream (openapi-gen `2f40a4f`): OCaml 4.14 for
  `gcloud`, `gcloud-lwt`, `gcloud-auth-service-account`, the `gcloud-api-*` packages,
  `gcloud-gen`, `gcloud-services` and `gcloud-services-lwt`; 5.1 for `gcloud-eio`,
  `gcloud-async`, `gcloud-services-eio` and `gcloud-services-async` (Async on 4.14 would need
  an `openapi-async` for it). Done on branch `ocaml-414` (`dev/notes/ocaml-414.md`).
- **Relation to `gapi-ocaml`:** read (`dev/notes/gapi-ocaml.md`). Blocking curl, a generator
  its README calls experimental, no application default credentials: sharing code is not
  realistic.

## 7. First steps

1. Decide 6.1, 6.2 and 6.3 (the recommendations let Phase 0 start without further input).
2. Phase 0, steps 1 to 4.
3. Done: the two studies (`dev/notes/gapi-ocaml.md`, `dev/notes/proto-annotations.md`).

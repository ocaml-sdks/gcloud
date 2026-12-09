# To do

What is open. The release steps themselves are in
[dev/RELEASE.md](dev/RELEASE.md).

## Before 0.1.0

- When openapi-gen tags its 0.1.0: `dev/openapi-gen-pin.sh` with the tag,
  `gen/gen-api.sh`, the builds and tests of `dev/RELEASE.md` (OCaml 5.4,
  5.1 and 4.14, each package alone, the examples outside the repository,
  the whole APIs), and the live checks with the three runners.
- `dev/RELEASE.md`: the list of what was checked, for the tagged state.
- The guides' links to examples point to `tree/main`: to the release's
  tag.

## After 0.1.0

To propose to openapi-gen, one at a time, in this order:

1. Subsets of a document by a list of operations to keep, upstream
   (`gen/src/subset.ml` does it for Discovery documents).
2. A richer runner signature: `protect` (a finaliser that runs on
   cancellation too, as `Gcloud_runtime.RUNNER.protect`), and a client
   function for a response's server-sent events.
3. A single-flight token cache.
4. A package of the fake server the tests use.

Also discussed there: OAuth 2 in a package of its own; constant headers
per operation; a word list or an `x-ocaml-name` extension for names.

Then, here:

- The consent flow and the refreshing user credentials on openapi-gen's
  `openapi-oauth2` package (the device flow, the browser flow with a
  loopback listener, a credentials provider), or kept as they are
  (`Gcloud_auth.Consent`, `gcloud-auth-consent`): to decide.
- The Vertex AI layer's streams on openapi-gen's function for events (it
  reads the body through `with_response_body` and `Openapi_runtime.Sse`).
- Compute's `x-goog-api-version`: a constant header of the operation,
  once openapi-gen has them (it is passed through the operation's custom
  response).
- `Gcloud_runtime`'s pages show text inherited from `Openapi_runtime`
  whose examples name other APIs: to be reworded upstream.

## Later

- gRPC and protobuf: what Google offers only over gRPC is out of reach
  ([Limits](doc/limits.md)): BigQuery Storage reads and writes, Pub/Sub's
  `StreamingPull`, Cloud Logging's tail, Firestore's listeners, Speech
  streaming, Bigtable's data API, Spanner sessions at scale. It takes
  protobuf code generated from `googleapis/googleapis`, a gRPC transport
  over HTTP/2 for each of Lwt, Eio and Async, with credentials, deadlines,
  retries and streams in both directions, and service layers over the
  streams (a streaming subscriber for Pub/Sub, a BigQuery Storage reader,
  Firestore listeners). First step: which HTTP/2 and gRPC libraries are
  usable with each concurrency library, and what a minimal
  `StreamingPull` takes. The protos are read only to make
  `gen/annotations`; nothing needs protobuf at build or run time.

## Not verified

- Domain-wide delegation: tested against a fake only (it needs a
  Workspace domain and its administrator).
- The metadata server and workload identity federation: against fakes
  only.
- Vertex AI: the shape of a safety block and of an error in the middle
  of a stream, as Google sends them (tested with scripted answers).
- Resource Manager: the subset's methods decoded on real answers (only
  its errors were seen).
- `.github/workflows/live.yml` has never run (it needs a service account
  and workload identity federation set up for the repository); the role
  names in its comments are from Google's documentation.
- The consent flow on macOS; the Eio and Async variants of
  `examples/workspace` against Google.

## Known problems

- `test/io`'s Lwt test, "a wait cancelled": failed once in 20 runs under
  load, never in 40 quiet runs.
- `test/services/logging`'s Lwt test: a timing margin, one failure in
  about 2,400 runs.
- `Gcloud_runtime.String_map.t` does not resolve in the pages of the
  `gcloud-api-*` packages (their odoc build does not see
  openapi-runtime).
- `dev/tools/*.py` (the annotation and measure scripts) were written when
  `gen/apis` listed every generated API: to check against its present
  content.
- Comments in implementation and test files cite review findings by
  number (about 160 lines): to reword as what the code does.

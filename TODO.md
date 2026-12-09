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

Also discussed there: a word list or an `x-ocaml-name` extension for
names.

To ask of `openapi-oauth2`, for the consent flow (each one a workaround
here):

- the client secret readable from an `Openapi_oauth2.client`
  (`Gcloud_oauth.client` keeps a copy, for the `authorized_user` file);
- a named signature for `Openapi_oauth2.Make`'s result (the runners'
  `.mli` say `module type of Openapi_oauth2.Make (Token_runner)
  (Oauth_lock)`, so `Oauth_lock` is public);
- the clock from the runner rather than the system's by default
  (`?now`: the tests pass their clock to each exchange);
- the endpoint in `Failed` errors (`Gcloud_oauth.error ?url` assumes the
  token endpoint);
- `Openapi_oauth2_loopback.open_browser` limited to an authorization
  endpoint's URLs (`Gcloud_auth_consent.open_browser` checks Google's
  first);
- `Openapi_oauth2.start` refusing an empty scope (Google refuses the
  authorization) and a parameter given twice in `~params`;
- a token answer whose `expires_in` does not decode: an `Unexpected`
  error whose body holds the tokens (`Gcloud_oauth.error` keeps only
  the status and reason of a 2xx).

The device flow for Google: a client of type "TVs and Limited Input
devices" (another file than the Desktop app's), Google's device
endpoint and its scopes, which are fewer; `Gcloud_oauth` gives only the
endpoint.

More candidates for openapi-gen, with its maintainer's view (all need
the owner's go-ahead there):

- Polling a long-running operation: a generic loop (deadline, backoff,
  cancel) taking from the SDK what "done" and "the result" are
  (`Gcloud_runtime.Operation`, `Helpers.wait`). Would take, in the
  runners.
- A page token met twice as an error of its own (`Page_cycle`). Would
  take, as a runner error.
- JWTs signed with RS256 and the JWT-bearer grant
  (`gcloud-auth-service-account`): the GitHub SDK has its own copy.
  Would take as a package of its own beside openapi-oauth2; low
  priority.
- The claims of an OpenID Connect ID token, read without checking its
  signature. Would take, in openapi-oauth2.
- SHA-256 and HMAC-SHA-256 from one place. Would take, in
  openapi-runtime (`Gcloud_auth.sha256` then goes).

Staying here (no other SDK needs them): the batching of the Logging
writer and of the Pub/Sub publisher, and the retry loop of conflicting
transactions.

To package on their own:

- The proto3 JSON codecs for jsont (64-bit integers as strings, bytes in
  both base64 alphabets, timestamps and durations with ptime, field
  masks, doubles with `NaN` and `Infinity`, `Struct` and `Value`), now
  in `Gcloud_runtime`: a repository of its own in the organisation.
- The guides' conversion (`doc/md2mld.ml`): a wrapper over openapi-gen's
  converter, as the Cloudflare SDK's; an executable in openapi-gen
  (`openapi-gen-guide`, not `md2mld`: opam has a package of that name)
  taking the pages, the repository's URL and the references would
  replace both.
- The spec update's workflow: openapi-gen has the names diff
  (`openapi-gen-diff`); a reusable workflow for the commit and the pull
  request could be shared.

Then, here:

- The Vertex AI layer's streams on openapi-gen's function for events (it
  reads the body through `with_response_body` and `Openapi_runtime.Sse`).
- `Gcloud_runtime`'s pages show text inherited from `Openapi_runtime`
  whose examples name other APIs: to be reworded upstream.

## Later

- gRPC and protobuf: what Google offers only over gRPC is out of reach
  ([Limits](doc/limits.md)): BigQuery Storage reads and writes, Pub/Sub's
  `StreamingPull`, Cloud Logging's tail, Firestore's listeners, Speech
  streaming (Spanner's and Bigtable's server streams exist over REST).
  The survey of the libraries is in
  [dev/notes/grpc.md](dev/notes/grpc.md): no released gRPC client is
  usable as it is with any of Lwt, Eio and Async; the strategy it
  recommends is a minimal gRPC client of our own over `h2` (a shared
  core, glue per runner with TLS and ALPN, around `h2`'s known gaps),
  with messages generated by `ocaml-protoc-plugin`, and libcurl as the
  fallback. Next step, after 0.1.0: a proof of concept receiving one
  Pub/Sub message through `StreamingPull` with Lwt (the notes list its
  steps), then with Eio and Async to measure the glue per runner. The
  protos are read only to make `gen/annotations` today; nothing needs
  protobuf at build or run time.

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
- The consent flow on `openapi-oauth2` against Google
  (`checks/workspace/live_lwt.ml`, steps in `dev/notes/workspace.md`).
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

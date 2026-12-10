# To do

What is open. The release steps themselves are in
[dev/RELEASE.md](dev/RELEASE.md).

## Next

To propose to openapi-gen, one at a time, in this order:

1. Subsets of a document by a list of operations to keep, upstream
   (`gen/src/subset.ml` does it for Discovery documents).
2. A richer runner signature: `protect` (a finaliser that runs on
   cancellation too, as `Gcloud_runtime.RUNNER.protect`), and a client
   function reading a response's items on demand (`stream_with` gives
   them to a callback).
3. A single-flight token cache.
4. A package of the fake server the tests use.

Also discussed there: a word list or an `x-ocaml-name` extension for
names.

The device flow for Google: a client of type "TVs and Limited Input
devices" (another file than the Desktop app's), Google's device
endpoint and its scopes, which are fewer; `Gcloud_oauth` gives only the
endpoint.

Staying here (no other SDK needs them): the batching of the Logging
writer and of the Pub/Sub publisher, and the retry loop of conflicting
transactions.

To package on their own:

- The guides' conversion (`doc/md2mld.ml`): a wrapper over openapi-gen's
  converter, as the Cloudflare SDK's; an executable in openapi-gen
  (`openapi-gen-guide`, not `md2mld`: opam has a package of that name)
  taking the pages, the repository's URL and the references would
  replace both.
- The spec update's workflow: openapi-gen has the names diff
  (`openapi-gen-diff`); a reusable workflow for the commit and the pull
  request could be shared.

Then, here:

- The Vertex AI layer's streams on openapi-gen's `stream_with` and
  `Openapi_runner.Stream.sse`. The layer reads the body on demand through
  `with_response_body`, cuts it into events with `Openapi_runtime.Sse`
  fed line by line, and retries on its own. What it needs upstream: a
  pulled form of `stream_with` (the layer's `next`, written once over
  `Gcloud_runtime.RUNNER`; Async's pipe, closed by its reader while a
  chunk is awaited, ends the transfer), whereas `on_item` is pushed; a
  per-call choice of the failures retried (a 503 or 408 of a `POST`, not
  a transport error, a 500 or a 504; an error event before the first
  item); and an exact size cap in `Stream.sse`, which does not count the
  complete lines of an event in the read that ended the event before it
  (a 17 MiB line passes there), and which cannot tell the events of
  `finish` (a body ended within an event) from the others.
- `Gcloud_runtime`'s pages show text inherited from `Openapi_runtime`
  whose examples name other APIs: to be reworded upstream.

## For a release

No release is planned yet.

- When openapi-gen tags its 0.1.0: `dev/openapi-gen-pin.sh` with the tag,
  `gen/gen-api.sh`, the builds and tests of `dev/RELEASE.md` (OCaml 5.4,
  5.1 and 4.14, each package alone, the examples outside the repository,
  the whole APIs), and the live checks with the three runners.
- `dev/RELEASE.md`: the list of what was checked, for the tagged state.
- The guides' links to examples point to `tree/main`: to the release's
  tag.

## Later

- gRPC: the client runs (`gcloud-grpc` and its runners,
  [gRPC](doc/grpc.md)), with Pub/Sub's messages generated. It needs a
  fork of `h2` (`ocaml-sdks/ocaml-h2`): the reset of one stream, a
  graceful GOAWAY and fixes, as one branch per change (`pr/*`) and
  together in `grpc-client-next`. Two of them are open upstream (`h2`
  pull requests 281, the body cut at the window, and 282, PINGs at
  shutdown); the others follow, the reset of a stream last, as a
  comment on `h2`'s pull request 224. The `pr/*` branches of the fork
  back these pull requests: no forced push to them. Next: a Pub/Sub
  subscriber over `StreamingPull` (leases, flow control,
  acknowledgements batched), written once over `Gcloud_grpc.Client.S`;
  the messages of BigQuery Storage's read API and a reader over its
  server stream; the connection window that one stalled call holds for
  the others ([Limits](doc/limits.md#grpc)).

## Not verified

- gRPC against Google: GOAWAY, REFUSED_STREAM, a keepalive timeout and
  reconnection were seen only against the fake server (the live checks
  ran on one connection each); a stalled call holding the connection's
  window was shown offline only; no API but Pub/Sub was called.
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
- The consent flow on macOS, and with Eio and Async against Google and a
  real browser (offline, each runner runs the whole loopback flow against
  a fake token endpoint: `test/auth`); the Eio and Async variants of
  `examples/workspace` against Google.

## Known problems

- `Gcloud_runtime.String_map.t` does not resolve in the pages of the
  `gcloud-api-*` packages (their odoc build does not see
  openapi-runtime).
- `dev/tools/*.py` (the annotation and measure scripts) were written when
  `gen/apis` listed every generated API: to check against its present
  content.

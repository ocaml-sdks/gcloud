# To do

What is open. The release steps themselves are in
[dev/RELEASE.md](dev/RELEASE.md).

## Next

To propose to openapi-gen, one at a time, in this order:

1. Subsets of a document by a list of operations to keep, upstream
   (`gen/src/subset.ml` does it for Discovery documents).
2. A richer runner signature: `protect` (a finaliser that runs on
   cancellation too, as `Gcloud_runtime.RUNNER.protect`).
3. A single-flight token cache.
4. A package of the fake server the tests use.

Also discussed there: a word list or an `x-ocaml-name` extension for
names. To report there: with Eio and Async, `stream_with` and
`with_stream` read a whole answer under `~whole` outside the reads that
their timeout bounds (`eio/openapi_eio.ml:1336`,
`async/openapi_async.ml:1062` at `1742357`), so that an answer held
after its headers is not cut (`test/io`); and with Eio, a `next` of
`with_stream` still waiting in a fiber outside `f` when `f` returns
kept the connection open until data came, in one run, where the
reader's documentation says it gives `None` (a `next` that
`Fiber.first` cancels is fine).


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

- The Vertex AI layer's streams on the runners' `with_stream` with a
  `~verdict`. The layer reads the body through `with_response_body`,
  cuts it into events with `Openapi_runtime.Sse` fed line by line, and
  retries on its own. On `with_stream`
  ([notes](dev/notes/services-vertexai.md#on-with_stream)), the expected
  outputs stay the same but for two lines: `with_stream`'s timeout does
  not count the consumer's pauses between two reads, which the layer's
  does and documents, and with Eio and Async a whole answer read with
  `~whole` is not bounded by the timeout. Also missing upstream: a way
  to tell `Stream.sse`'s size failure from others (the layer matches its
  text to keep its own message); a way for an item to know that its
  event is the one the body ended in (`~partial` set to fail refuses a
  last event that decodes, which the layer gives); and a form of
  `with_stream`
  that a scripted runner can implement without writing the retry loop
  again (the test's takes 90 lines). The layer would be 46 lines shorter,
  the tests 90 longer.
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
  graceful GOAWAY, a connection window apart from the streams' and
  fixes, as one branch per change (`pr/*`) and together in
  `grpc-client-next2`. Two of them are open upstream (`h2`
  pull requests 281, the body cut at the window, and 282, PINGs at
  shutdown); the others follow, the reset of a stream last, as a
  comment on `h2`'s pull request 224. The `pr/*` branches of the fork
  back these pull requests: no forced push to them. Next: a Pub/Sub
  subscriber over `StreamingPull` (leases, flow control,
  acknowledgements batched), written once over `Gcloud_grpc.Client.S`;
  the messages of BigQuery Storage's read API and a reader over its
  server stream.

## Not verified

- gRPC against Google: GOAWAY, REFUSED_STREAM, a keepalive timeout and
  reconnection were seen only against the fake server (the live checks
  ran on one connection each); a stalled call leaving the other calls of
  its connection going was shown offline only; no API but Pub/Sub was
  called.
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

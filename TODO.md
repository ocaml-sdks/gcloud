# To do

What is open. The release steps themselves are in
[dev/RELEASE.md](dev/RELEASE.md).

## Next

To propose to openapi-gen. None of it blocks gcloud: each one moves
upstream a piece that every SDK needs. Its state there is to be asked
first. By what it brings:

1. A single-flight token cache: calls starting together once a token
   has expired fetch one token, not one each. `Gcloud_auth` has its
   own; it is easy to get subtly wrong, so one tested version shared by
   the SDKs is worth having.
2. A richer runner signature: `protect` (a finaliser that runs on
   cancellation too, as `Gcloud_runtime.RUNNER.protect`) and
   `Client.with_` (code written over the signature derives clients with
   other settings: the media layer, the Vertex AI generations). The
   service layers rely on them; while they are only here, gcloud's
   runner signature is a superset of upstream's, against a uniform way
   to use the SDKs.

Of less weight, saving duplication or maintenance only:

3. A package of the fake server the tests use.
4. Subsets of a document by a list of operations to keep
   (`gen/src/subset.ml` does it for Discovery documents: of use to the
   other SDKs more than here).

Also discussed there: a word list or an `x-ocaml-name` extension for
names.

Of more weight than all of these, and a project rather than a
proposal: moving onto openapi-navette. openapi-gen has a runner over
httpc (`ocaml-sdks/navette`), `Openapi_navette.Make_driver`, written
once for httpc's Eio, Lwt and Async drivers: connections kept and
shared over HTTP/1.1 or HTTP/2, a request httpc did not send sent again
whatever its method, compressed responses decoded. gcloud's runners
are over openapi-lwt, openapi-eio and openapi-async (curl, cohttp or
fetch). The move would take:

- `Gcloud_lwt`, `Gcloud_eio` and `Gcloud_async` over
  `Make_driver (Httpc_lwt)` and the others (or one runner written once
  over httpc's client signature, as openapi-navette is), keeping the
  client's Google parts (credentials, endpoints, universe, the plain
  `http` check, the API key) and the pieces of `Gcloud_runtime.RUNNER`
  (`with_response_body` over its `download`, the media's `exchange`);
  the token client of `Gcloud_auth` on the same driver;
- `httpc` and its drivers' packages (`navette-lwt`, `navette-eio`,
  `navette-async`, their `-ssl` variants) pinned as navette-kit is, until
  they are on opam, and a choice of TLS (ocaml-tls or OpenSSL);
- whether the curl, cohttp and `fetch` backends stay (`fetch` for
  js_of_ocaml has no httpc driver);
- the tests and checks on each driver (`test/io`, `test/media`, the
  live checks), and the logs check (what httpc's sources print at
  `Debug`);
- for the one-attempt callers (media, Vertex AI), a way to tell a
  request httpc did not send: openapi-gen's runners retry it
  (`Retry.not_sent`), but the error that reaches
  `Gcloud_runtime.failure_verdict` is a `Transport` error either way;
- later, `gcloud-grpc`'s transport on httpc's HTTP/2 instead of the
  fork of `h2`: the transport code here is shaped to move there (no I/O
  in the core, a small runner signature, nothing specific to Google in
  the connection).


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

- `Gcloud_runtime`'s pages show text inherited from `Openapi_runtime`
  whose examples name other APIs: to be reworded upstream.

## For a release

No release is planned yet.

- When navette-kit is on opam: its pin dropped (`vendor/NAVETTE_VERSION`,
  `dev/navette-pin.sh`, the workflows' `opam pin`, the README).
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
  back these pull requests: no forced push to them. Pub/Sub's
  streaming subscriber is in `gcloud-services-grpc`, BigQuery Storage's
  reader in `gcloud-bigquery-storage`.
- BigQuery Storage: avro-simple's gaps (allocations sized by an
  untrusted count, `Invalid_argument` on a negative length or a union
  index out of range, the size of a block of negative count not read,
  named records not registered by `Schema_json`), to report upstream,
  with the fork's change for OCaml 4.14; then a release of avro-simple
  instead of the fork (`dev/notes/bigquery-storage.md`). Arrow blocks
  decoded (no Arrow library for OCaml); the responses' LZ4 compression;
  a layer over the Write API (its messages are packaged).
- Pub/Sub's streaming subscriber: handing out messages only once their
  first deadline is confirmed with exactly-once delivery (as Google's
  clients do); `protocol_version`; flow-control limits changed while
  running.
- API calls whose answers are credentials or secrets as secret
  operations (`Openapi_runtime.op.secret`), so that `GCLOUD_LOG=trace`
  prints no body of theirs: Secret Manager's `access` (the payload), IAM
  Credentials' `generateAccessToken`, `generateIdToken`, `signBlob` and
  `signJwt` (Storage's signed URLs sign through it). The service layers
  can mark the operations they build; for the generated ones, an
  annotation in `gen/annotations` that the generator turns into
  `~secret:true`, which openapi-gen's generator would need to support.

## Not verified

- gRPC against Google: GOAWAY and the next connection, Pub/Sub ending
  streams and the subscriber reopening them, streams outliving their
  token, and leases of minutes were seen live in the soak check
  (`checks/grpc/soak`, 75 minutes, `dev/notes/grpc.md`); REFUSED_STREAM,
  a keepalive timeout, a lost connection and a failed connection attempt
  were not (seen against the fake server only). A stalled call leaving
  the other calls of its connection going was shown offline only; no API
  but Pub/Sub and BigQuery Storage was called. BigQuery Storage's
  resumption of a stream (after each status retried, GOAWAY, a lost
  connection) was seen offline only: in 75 minutes of reading, across a
  token's expiry and the connection's GOAWAY, Google sent no status to
  retry. The subscriber's flow control against a server that sends past
  the limits, and a lease extension refused with exactly-once delivery,
  were seen offline only.
- Domain-wide delegation: tested against a fake only (it needs a
  Workspace domain and its administrator).
- The metadata server and workload identity federation: against fakes
  only.
- Vertex AI: the shape of a safety block and of an error in the middle
  of a stream, as Google sends them (tested with scripted answers).
- Resource Manager: the subset's methods decoded on real answers (only
  its errors were seen).
- `Gcloud_eio.make ~transport` (openapi-eio's other transports, such as
  httpc's): not tried.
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

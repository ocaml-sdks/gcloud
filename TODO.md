# To do

What is open. The release steps themselves are in
[dev/RELEASE.md](dev/RELEASE.md).

## Next

To propose to openapi-gen, or to evaluate against what it has. None of
it blocks gcloud: each one moves upstream a piece that every SDK needs.
Its state there is to be asked first. By what it brings:

1. `Gcloud_auth`'s token cache (`S.credentials`) on openapi-oauth2's
   providers (`Openapi_oauth2.Make`'s `grant_credentials`,
   `jwt_credentials`, `credentials`): one tested version shared by the
   SDKs is worth having. Their behaviour is the cache's (one renewal at
   a time, a valid token kept through a failed renewal for a cooldown,
   as is a new token within the margin, a failure shared by the
   waiters), and `Make` needs of a runner only its promises and `run`:
   for `grant_credentials`, `Gcloud_auth.IO`'s promises with a `run`
   never called would do. What differs, to propose upstream first:
   - Errors: a provider fails with `Openapi_runner.Error`, an
     `Openapi_oauth2.error` made a runner's error; gcloud's are typed
     (`Gcloud_auth.error`, `Gcloud_runtime.Error (Auth _)` from the
     runners, `Error` from `token`). Keeping them needs an
     `Openapi_oauth2.error` case that carries the caller's error, or
     providers over the caller's error type. An exception from the
     grant is the failure of the request that started the renewal only
     (no token kept, the waiters renew again); gcloud makes it
     `Invalid_credentials`.
   - The clock: `grant_credentials` takes it from an
     `Openapi_oauth2.client`, in `Ptime.t`; gcloud's are
     `now : unit -> float` and a float `expiry`. A `?now`, as
     `jwt_credentials` has, would do.
   - A token that arrives already expired becomes the current token and
     goes with the request that renewed it, even when the one it
     replaces was still valid; the next request renews again. gcloud
     refuses it (`Invalid_credentials`) and keeps the current token.
   - The provider gives headers. `token`, `invalidate` and `authorize`
     (public) need the token, read back from `Authorization`; and the
     headers that a rejection is compared with must be the bearer
     alone, since `with_quota_project` changes `x-goog-user-project`
     over a shared cache.
   - The lock: upstream's single renewal needs a real lock with Lwt and
     Async (`Lwt_mutex`, a throttle), where `Gcloud_auth.IO.with_lock`
     is the identity (the waiters share the renewal's promise): `IO`
     would change, or the cache would move to each runner. With Lwt,
     cancelling the request whose renewal runs does nothing (the
     renewal is under `Lwt.no_cancel`), where gcloud's waiter is
     cancelled at once and the renewal goes on (`Lwt.protected`).
   - Defaults, given as arguments: a margin of 300 s and a cooldown of
     30 s, gcloud's 225 s and 15 s.

   Staying in gcloud either way: the record's describe, quota project,
   project id, universe domain and `refreshable`, `static`, and the
   providers themselves (metadata server, service account, user,
   external account, impersonation). The move replaces about 130 lines
   of `Gcloud_auth` with an adapter of about the same size. If upstream
   takes the error and clock points, the API changes in `Gcloud_auth.IO`
   only (a real lock, for the runners' and the tests' own instances), or
   in where `credentials` is, if the cache moves to each runner.
2. The settings of `Client.with_` that gcloud's layers use beyond
   `Openapi_runner.RUNNER`'s `with_`: `~credentials:false` (media
   session URIs on another host, signed URLs) and `on_response` (the
   `Retry-After` of a failed response, for the media downloads and
   Vertex AI's generations, which retry by themselves). Until then,
   `Gcloud_runtime.RUNNER` keeps a `Client.with_` of its own, a superset
   of upstream's (it also has `on_retry` and `verdict`), and its `run`
   raises rather than returning a result.

Of less weight, saving duplication or maintenance only:

3. A package of the fake server the tests use.
4. Subsets of a document by a list of operations to keep
   (`gen/src/subset.ml` does it for Discovery documents: of use to the
   other SDKs more than here).

Also discussed there: a word list or an `x-ocaml-name` extension for
names.

gcloud's runners are over openapi-lwt, openapi-eio and openapi-async;
openapi-eio is openapi-navette's runner over httpc's Eio driver, and
httpc is the default backend of openapi-lwt and openapi-async, which
gcloud's tests, checks and examples use (Lwt's cohttp backend in three
tests, `fetch` under js_of_ocaml, which has no httpc driver). Left:

- `Gcloud_auth.S.http`'s `send` answers a message, not the runner's
  error: the code exchange of openapi-oauth2's flows, one attempt
  through `Gcloud_oauth.Token_runner`, is not sent again when httpc did
  not send it (`Not_sent`). Giving the error changes `http`'s type.

The device flow for Google: a client of type "TVs and Limited Input
devices" (another file than the Desktop app's), Google's device
endpoint and its scopes, which are fewer; `Gcloud_oauth` gives only the
endpoint.

Staying here (no other SDK needs them): the batching of the Logging
writer and of the Pub/Sub publisher, and the retry loop of conflicting
transactions.

To package on their own:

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

- gRPC: the client runs over httpc (`gcloud-grpc` and its runners,
  [gRPC](doc/grpc.md)), with Pub/Sub's messages generated. Pub/Sub's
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

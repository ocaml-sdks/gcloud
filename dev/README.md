# Development

The plan and the decisions are in [PLAN.md](../PLAN.md); notes on each
phase and study in `dev/notes/` (`phase0.md`, `phase1.md`, `auth.md`,
`phase3.md`, `media.md`, `port.md` (the move to openapi-gen),
`presence-impl.md`, `generator-pass-2.md`, `patch-constructors.md`,
`oneof.md` (proto oneof groups as unions), `workspace.md` (Gmail,
Sheets, Drive: the consent flow, delegation, batch requests' design),
`ocaml-414.md`, `review.md` (the reviews' findings and their fixes),
`services-*.md` (`services-datastore.md`: a design, not implemented), `vertex.md`
(Vertex AI's feasibility: the binding, Gemini calls, streaming, a layer's
sketch), `subset.md` (generating the methods a project calls: selection,
pruned documents, one module); sizes: `size.md`; `grpc.md`: gRPC, the
survey of the libraries, the proof of concept, the packages;
`pubsub-subscriber.md`: the streaming subscriber's design and what
Pub/Sub did live; `bigquery-storage.md`: the Storage Read API's reader,
avro-simple and its gaps, the retries and their sources); releasing
in [RELEASE.md](RELEASE.md).

## openapi-gen and protojson-jsont

The generator library, the runtime and the runners are
[openapi-gen](https://github.com/ocaml-sdks/openapi-gen), and proto3's
JSON codecs (`Gcloud_runtime`'s timestamps, durations, field masks,
64-bit integers, bytes and doubles)
[protojson-jsont](https://github.com/ocaml-sdks/protojson-jsont); neither
is released. `vendor/OPENAPI_GEN_VERSION` and
`vendor/PROTOJSON_JSONT_VERSION` are the commits this repository is
tested with, and the one place each is written: the opam files pin them
(`pin-depends`, from the `*.opam.template` files) and CI reads them.
`dev/openapi-gen-pin.sh [REV]` and `dev/protojson-jsont-pin.sh [REV]` move
a pin: they record the commit, rewrite the templates (both pins) and
regenerate and lint the opam files.

Either pin them in the switch:

```sh
opam pin add -n git+https://github.com/ocaml-sdks/openapi-gen.git#$(cat vendor/OPENAPI_GEN_VERSION)
for p in navette-kit navette-wire httpc httpd navette-lwt navette-eio navette-async; do
  opam pin add -n $p.0.1 git+https://github.com/ocaml-sdks/navette.git#$(cat vendor/NAVETTE_VERSION)
done
opam pin add -n git+https://github.com/ocaml-sdks/protojson-jsont.git#$(cat vendor/PROTOJSON_JSONT_VERSION)
opam install --deps-only --with-test ./*.opam
```

or, to work on them too, put checkouts at `vendor/openapi-gen` and
`vendor/protojson-jsont` (git-ignored; dune builds them as vendored
directories, only what is used), e.g. symbolic links to sibling
checkouts at those commits:

```sh
git clone https://github.com/ocaml-sdks/openapi-gen.git ../openapi-gen
git -C ../openapi-gen checkout --detach $(cat vendor/OPENAPI_GEN_VERSION)
ln -s ../../openapi-gen vendor/openapi-gen
git clone https://github.com/ocaml-sdks/protojson-jsont.git ../protojson-jsont
git -C ../protojson-jsont checkout --detach $(cat vendor/PROTOJSON_JSONT_VERSION)
ln -s ../../protojson-jsont vendor/protojson-jsont
```

### navette, for openapi-runtime and the runners

`openapi-runtime` depends on `navette-kit`, and the runners on httpc and
its drivers, which send their requests: `openapi-lwt` and `openapi-async`
on `httpc`, `navette-kit` and `navette-lwt` or `navette-async` (httpc is
their default backend), `openapi-eio` on `openapi-navette`, `httpc` and
`navette-eio`. They come from
[ocaml-sdks/navette](https://github.com/ocaml-sdks/navette), which is not
on opam either. Its packages are pinned as version 0.1 (the version
openapi-gen's packages ask for; a pin without a version would not
satisfy the bounds) at the commit of `vendor/NAVETTE_VERSION`: by the
opam files (written by `dev/openapi-gen-pin.sh` with the others), where
`gcloud` names `navette-kit` and each runner's package the others its
runner needs (`navette-wire`, `httpc`, `httpd` and the driver), so that
the packages of this repository pinned together pin all seven; and by
CI likewise. `dev/navette-pin.sh [REV]` moves the commit. Pin them in
the switch (above), or put a checkout at that commit at `vendor/navette`
(git-ignored). dune builds only what is used of a vendored directory:
`navette-kit`, `navette-wire`, `httpc`, and the drivers of the runners
built, whose dependencies (`tls`, `ca-certs`, `camlzip`,
`mirage-crypto-rng`...) are then needed.

### h2, for gRPC

The gRPC packages use h2 and hpack from a fork,
[ocaml-sdks/ocaml-h2](https://github.com/ocaml-sdks/ocaml-h2), at the
commit of `vendor/OCAML_H2_VERSION`: `gcloud-grpc`'s opam file pins them
(written by `dev/openapi-gen-pin.sh` with the others) and CI pins the
fork. `dev/ocaml-h2-pin.sh [REV]` moves it. Pin it in the switch
(`opam pin add -n git+https://github.com/ocaml-sdks/ocaml-h2.git#$(cat
vendor/OCAML_H2_VERSION)`), or put a checkout at that commit at
`vendor/ocaml-h2` (git-ignored). With `--only-packages`, the vendored
h2 and hpack are kept (dune never masks vendored packages).

### avro-simple, for BigQuery Storage

`gcloud-bigquery-storage` decodes BigQuery Storage's Avro rows with
[avro-simple](https://github.com/tmcgilchrist/avro-simple), from a fork,
[ocaml-sdks/avro-simple](https://github.com/ocaml-sdks/avro-simple),
which builds it on OCaml 4.14, at the commit of
`vendor/AVRO_SIMPLE_VERSION`: `gcloud-bigquery-storage`'s opam file pins it
(written by `dev/openapi-gen-pin.sh` with the others) and CI pins the
fork. `dev/avro-simple-pin.sh [REV]` moves it. Pin it in the switch
(`opam pin add -n git+https://github.com/ocaml-sdks/avro-simple.git#$(cat
vendor/AVRO_SIMPLE_VERSION)`), or put a checkout at that commit at
`vendor/avro-simple` (git-ignored).

## Layout

- `gen/`: the generator.
  - `src/discovery.ml`: Discovery documents rewritten into the OpenAPI form
    the generator reads, with `x-google-*` extensions;
    `src/profile_google.ml`: the generator profile for Google APIs;
    `src/main.ml`: `gcloud-gen` (one library per API version; `--dune-inc`
    and `-o` (one module) for users' projects; `--fetch`; `--package` for
    this repository's package stanzas); `src/subset.ml`: `--methods`, the
    methods of a file and what they need, as a pruned Discovery document
    (`--prune`).
  - `apis`: the API versions packaged, those the service layers use.
    `subsets`: the API versions generated in part, into a layer's library
    (`aiplatform:v1` into `services/vertexai/api`) or into a private one
    (`test/apis/`), with the methods kept in `methods/` (`gcloud-gen
    --methods`: `gen/update-spec.sh` prunes their documents,
    `gen/gen-api.sh` generates them). `spec/`: their Discovery documents
    (the subsets' pruned), pinned to a commit of
    `googleapis/discovery-artifact-manager` (`spec/VERSION`).
  - `pages.json` (the items member of the paginated methods the
    generator's rule does not resolve) and `annotations/` (the result types
    of long-running operations, `dev/tools/lro_annotations.py`, and the
    proto3 presence of members and the alternatives of their `oneof`
    groups, `dev/tools/presence_annotations.py`, its guard keeping back
    changes of the generated types, `oneof_guard.py` for unions): for
    the 311 preferred versions (201 files: those with something to
    annotate, and `iam` v1), installed with `gcloud-gen`
    (`share/gcloud-gen`, `gen/dune`), with `fetch.sh` (`gcloud-gen-fetch`).
  - `test/`: the generator on a synthetic Discovery document; `test/subset/`
    its subsets; `test/secret/` the methods marked as holding secrets
    (`Profile_google.secret_methods`), and a whole document without one,
    which fails.
- `api/<api>/`: the eight generated packages (committed), `gcloud-api-<api>`,
  with a library per version (`api/<api>/<version>/`,
  `gcloud-api-<api>.<version>`) and an odoc index. Their stanzas in
  `dune-project`, between markers, are generated too.
- `runtime/`: `Gcloud_runtime` (`gcloud.runtime`), `auth/` (`gcloud.auth`;
  `service_account/`: `gcloud-auth-service-account`; `consent/`:
  `gcloud-auth-consent`, the consent's credential file), `oauth/`
  (`gcloud.oauth`: Google's endpoints and checks for `openapi-oauth2`'s
  consent flow), `media/` (`gcloud.media`), and the runners `lwt/`,
  `eio/`, `async/` (`Openapi_lwt.Make (Gcloud_runtime.Api)` and the like,
  and `Openapi_oauth2.Make` over their token client).
- `services/<service>/`: the service layers (`gcloud-services.<service>`)
  and their instances (`lwt/`, `eio/`, `async/`).
- `test/`: offline tests, each in the most downstream package it links:
  `test/` (errors, credentials, URLs, time types), `auth/` (credentials
  against fakes of the token endpoints, metadata server, IAM Credentials,
  STS; the consent's code exchange, and its whole loopback flow with the
  listener run as the guide runs it with each runner), `oauth/` (`Gcloud_oauth`: the client
  file, the authorization URL, grants, errors; natively and with
  js_of_ocaml), `consent/` (the 0600 file, the browser, the loopback
  flow with Google's client against a simulated browser; the listener
  itself is tested by `openapi-oauth2-loopback`), `io/`
  (pages, operations, retries against a fake API), `media/`
  (uploads and downloads against a fake of Cloud Storage, with faults),
  `services/` (the layers against fakes); with Lwt, Eio and Async;
  `offline_http/` (the httpc client of the Lwt and Async tests: no TLS,
  no proxy);
  `secret_ops/` (which generated operations are secret, no network).
  `apis/`: the private libraries (no package, not installed; committed,
  `gen/subsets`) of the APIs not packaged that the tests, checks and
  guides' examples call, one per API with the methods they use, under the
  names the packages had: `gcloud_compute_v1`, `gcloud_run_v2`,
  `gcloud_cloudresourcemanager_v3`, `gcloud_discovery_v1`,
  `gcloud_gmail_v1`, `gcloud_sheets_v4`, `gcloud_drive_v3`. A test of a
  package reaches them under `dune build -p PACKAGE` (a stanza with no
  package is kept) and with `opam install --with-test` (the archive is
  the whole repository); their dependencies (`gcloud.runtime`,
  `gcloud.media`, `jsont`, `ptime`) come with `gcloud`.
- `checks/`: what needs the network (not run by `dune test`): `live/`
  (anonymous); with credentials, creating and deleting
  `gcloud-ocaml-check-*` resources in `GCLOUD_CHECK_PROJECT`:
  `live_api/`, `media/`, `services/*/` (Lwt, Eio and Async; Vertex AI's,
  `services/vertexai/`, only calls models, about 700 tokens a runner), `compute/`
  (Compute Engine's own operations: a network, a disk and an `e2-micro`
  instance, a cent or so); `auth/` (which credentials this machine has),
  `workspace/` (a user's consent, Gmail read only, Sheets and Drive on
  `gcloud-ocaml-check-*` files: `dev/notes/workspace.md`),
  `js/` (js_of_ocaml under node).
- `doc/`: the guides (Markdown; `doc/odoc/` their odoc pages, promoted by
  `doc/md2mld.exe`, and the packages' index pages); `doc/examples/`: the
  guides' and the README's OCaml code, compiled; `doc/snippets.exe` copies
  its regions into the Markdown, and `dune test` fails when they differ
  (`dune promote` updates the Markdown).
- `examples/`: complete programs, using the packages' public names, which
  build outside this repository; `examples/generate_api`,
  `examples/generate_subset` and `examples/workspace` (Gmail, Sheets and
  Drive) are projects of their own (they run the installed `gcloud-gen`),
  not built here.
- `dev/`: `doccheck/` (odoc on the descriptions of Discovery documents),
  `tools/` (annotations, names diff, studies), `genall.sh` (every
  document generated and compiled), `whole-apis.sh` (the API versions of
  `whole-apis`, large APIs that are not packaged, fetched,
  generated whole and compiled: CI's `whole-apis` job),
  `subset-check.sh` (subsets of the packaged APIs and of those of
  `whole-apis` against their whole bindings), `openapi-gen-pin.sh`,
  `navette-pin.sh`, `protojson-jsont-pin.sh`, `ocaml-h2-pin.sh`,
  `avro-simple-pin.sh`.
- `grpc/`: `gcloud-grpc` (the core, without I/O), `fake/`
  (`gcloud-grpc.fake`), `lwt/`, `eio/`, `async/` (the runners);
  `proto/pubsub/`: `gcloud-proto-pubsub`, `proto/bigquery_storage/`:
  `gcloud-proto-bigquery-storage` (generated by `gen/gen-proto.sh`);
  `test/grpc/`: the core, the client over a
  deterministic runner (virtual clock, sockets in memory) against the
  fake server, `runners/` each runner over localhost TLS (a test CA),
  `proto/` the descriptors; `checks/grpc/`: live, Pub/Sub with the
  three runners. `grpc/services/pubsub/`: `gcloud-services-grpc.pubsub`
  (the streaming subscriber, a functor) and its instances (`lwt/`,
  `eio/`, `async/`); `test/grpc/services/pubsub/`: Pub/Sub in memory
  over the fake server, the subscriber on the virtual clock against it,
  `runners/` with each runner over TLS; `checks/grpc/subscriber/`: live,
  with the three runners. `grpc/bigquery_storage/`:
  `gcloud-bigquery-storage` (the Storage Read API's reader, a
  functor, and the Avro rows' decoder) and its instances;
  `test/grpc/bigquery_storage/`: a fake Read API over the fake server,
  the reader on the virtual clock against it, the Avro decoder (`avro/`:
  rows BigQuery sent, a fixture), `runners/` with each runner over TLS;
  `checks/grpc/bigquery/`: live, with the three runners;
  `checks/grpc/soak/`: the soak check (below), Pub/Sub and BigQuery
  Storage for 75 minutes.

## Building and testing

`dune build` builds the checks too: they need `openapi-lwt-js`
(js_of_ocaml), `async` and `logs` (CI's `native` job installs them).
Every native program sends its requests with httpc: Eio's runner, and
openapi-lwt's and openapi-async's default backend; three Lwt tests link
`openapi-lwt-cohttp` instead (`test_logs_cohttp`, `test_media_cohttp`,
`test_loop_cohttp`). The other Lwt and Async offline tests give the
default backend a client without TLS nor proxy, and plain `http` to any
host as the backend's own (`test/offline_http`): they do not read the
machine's proxy variables. The trace tests (`test/io`,
`test/services/secretmanager`) keep the client the backend makes, which
reads the proxy variables and, at its first `https` connection, the CA
certificates, as Eio's tests do with their connection context.

```sh
dune build
dune test                                  # offline, and the guides' examples
dune build @doc                            # no warning expected
dune fmt
./_build/default/checks/live/live_lwt.exe  # network, no credentials
./_build/default/checks/live/live_eio.exe
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/live_api/live_lwt.exe  # creates and deletes
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/live_api/live_eio.exe  # resources in p
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/media/live_lwt.exe     # a bucket in p, ~4 MiB
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/media/live_eio.exe
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/services/storage/live_lwt.exe  # and the other layers
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/services/storage/live_async.exe # each layer, Async too
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/services/vertexai/live_lwt.exe # model calls, ~12 requests
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/grpc/live_lwt.exe   # gRPC: a topic and a subscription; live_eio.exe, live_async.exe
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/grpc/subscriber/live_lwt.exe  # the streaming subscriber: 9 topics and subscriptions, ~2 min
GCLOUD_CHECK_SWEEP=1 GCLOUD_CHECK_PROJECT=p ./_build/default/checks/grpc/subscriber/live_lwt.exe  # deletes every gcloud-ocaml-check-sub-*: a killed run's, and a concurrent run's
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/grpc/bigquery/live_lwt.exe  # the Storage Read API's reader: a dataset gcloud_ocaml_check_bqs_*, a public table read
GCLOUD_CHECK_SWEEP=1 GCLOUD_CHECK_PROJECT=p ./_build/default/checks/grpc/bigquery/live_lwt.exe  # deletes every gcloud_ocaml_check_bqs_* dataset
GCLOUD_SOAK_SMOKE=1 GCLOUD_CHECK_PROJECT=p ./_build/default/checks/grpc/soak/soak_lwt.exe  # the soak check, 3 minutes (below)
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/compute/live_lwt.exe   # and live_eio.exe
./_build/default/checks/auth/auth_check.exe # prints the ADC source; no token
node _build/default/checks/js/smoke.bc.js   # js_of_ocaml, network, no credentials
```

### The soak check

`checks/grpc/soak/` (`soak_lwt.exe`, `soak_eio.exe`, `soak_async.exe`)
runs the gRPC transport against Google for 75 minutes: on one channel
to Pub/Sub, a topic, an ordinary and an exactly-once subscription, a
publisher (a message every 2 s) and a streaming subscriber on each
(messages held for minutes, one past `max_extension`, some nacked), and
a third subscription opened just before the first access token's
refresh, so that its stream outlives that token; on one channel to
BigQuery Storage, a slow read of two streams of a public table
(`samples.natality`, five columns: about 70 KB a block, a block every
20 s), read again at the end to compare the rows. It logs, with the
seconds since its start, the connections (GOAWAY and its debug data,
closures and why, keepalive PINGs), the streams' ends and reopenings
with the token they were opened with, the reader's retries, the tokens
fetched (times only), memory and file descriptors every minute, then a
summary; it fails on a message not received, an exactly-once message
acknowledged twice, rows lost or different across a resumption, a read
or subscriber failed, an exception escaping, calls left open, memory
growing (the median RSS of the last third of the samples above the first
third's by more than 10 MiB, 32 MiB in runs under 30 minutes),
resources left. `scenario.ml`'s header lists its settings
(`GCLOUD_SOAK_MINUTES`, `GCLOUD_SOAK_SMOKE=1` for 3 minutes on the same
schedule, `GCLOUD_SOAK_IDLE=A-B` for minutes without publishing, the
table, the pace). It is not run by CI nor by `live.yml` (too long): run
it by hand, a runner per process, each under a memory limit, e.g.

```sh
for r in lwt eio async; do
  GCLOUD_CHECK_PROJECT=p systemd-run --user --scope -q -p MemoryMax=1G \
    timeout 6000 ./_build/default/checks/grpc/soak/soak_$r.exe > soak-$r.log 2>&1 &
done; wait
```

SIGINT and SIGTERM end a run early, with its cleanup; a run killed
otherwise leaves `gcloud-ocaml-check-soak-RUNNER-*` topics and
subscriptions, which `GCLOUD_CHECK_SWEEP=1` deletes (that runner's,
when none of its runs is going). Its cost: a few tens of megabytes read
from BigQuery Storage, about 2,000 Pub/Sub messages per subscription.
What Google did in its runs: `dev/notes/grpc.md` (the soak check).

Each package builds alone, as opam builds it: `dune build -p PACKAGE
@install @runtest`, with its dependencies installed (CI's `opam-install`
job).

OCaml 4.14 (`gcloud`, `gcloud-lwt`, `gcloud-auth-service-account`,
`gcloud-auth-consent`, `gcloud-gen`, `gcloud-services`, `gcloud-services-lwt`, the API packages,
`gcloud-grpc`, `gcloud-grpc-lwt`, `gcloud-proto-pubsub`,
`gcloud-proto-bigquery-storage`, `gcloud-services-grpc`,
`gcloud-services-grpc-lwt`, `gcloud-bigquery-storage`,
`gcloud-bigquery-storage-lwt`; CI's `ocaml-4_14` job), in a 4.14 switch, without the Eio and Async
packages: `dune build --build-dir _build_414 --only-packages LIST @install
@runtest` (the checks' Lwt executables build the same way).

## Regenerating

```sh
gen/gen-api.sh            # api/, the subsets' libraries, the API packages' stanzas and opam files, from gen/spec/
gen/update-spec.sh [REV]  # gen/spec/ at discovery-artifact-manager REV (the subsets pruned) and the examples' pruned documents, regenerate, summarise
```

`dev/subset-check.sh [DISCOVERY.json...]` generates subsets of the
packaged APIs and of those of `dev/whole-apis` (fetched), or of the
documents given, and compares them with the whole bindings
(`dev/notes/subset.md`, "Checks"; results in `dev/subset-check/out/`).
`dev/whole-apis.sh OUT [API VERSION]` generates and compiles whole APIs
in the dune workspace `OUT` (outside the repository, on disk: 330 MB), as
CI's `whole-apis` job does (16 API versions, 90 s with 4 jobs).

`gen/gen-proto.sh [--update] GOOGLEAPIS PROTOBUF_INCLUDE` regenerates
every gRPC API's package, `proto/pubsub/` (`gcloud-proto-pubsub`:
Pub/Sub's messages and a typed gRPC descriptor per method) and
`proto/bigquery_storage/` (`gcloud-proto-bigquery-storage`: the
messages of `google.cloud.bigquery.storage.v1`, with
`google/rpc/status.proto`, which they import, and the descriptors of
`BigQueryRead` and `BigQueryWrite`), from a git checkout of googleapis
at the commit in `gen/proto/VERSION` (`--update` records the checkout's
commit instead) and the `include/` directory of a protoc release, with
`protoc`, ocaml-protoc-plugin's `protoc-gen-ocaml`, `ocamlfind` and
`ocamlformat` on `PATH`. It compiles the `.proto` files without their
comments (checking that protoc reads the same descriptors) and takes
each method's kind from the descriptors; twice gives the same tree. Its
output is committed: building needs neither protoc nor the plugin.

`gen/gen-api.sh` twice gives the same tree (CI checks it). An API version
is packaged only when a service layer depends on it: add a line to
`gen/apis`, then run `gen/update-spec.sh` with the pinned commit
(`gen/spec/VERSION`). A test, check or guide's example calling another
API uses its private subset: a line in `gen/subsets` (`NAME VERSION
test/apis/NAME gcloud_NAME_VERSION -`) and the methods in
`gen/methods/NAME.VERSION` (add to them when a caller needs more), then
`gen/update-spec.sh` with the pinned commit. The annotations are in
`gen/annotations` for the preferred versions, else run the annotation
tools (`dev/notes/presence-impl.md`). `python3 -I
dev/tools/oneof_guard_test.py` tests the annotation guard for unions
(no protoc needed). `dev/doccheck/doccheck.sh
DISCOVERY.json...` runs odoc on the descriptions of documents.

## CI

`.github/workflows/`: `ci.yml` (build, tests, docs, formatting, opam
lint, each package with opam, the OCaml 4.14 packages with 4.14, the
regeneration check, the examples outside the repository, js_of_ocaml,
whole APIs generated and compiled),
`spec-update.yml` (weekly: the latest
Discovery documents, a pull request with what changed), `live.yml`
(manual, disabled until set up: the live checks with Workload Identity
Federation; its header says what to set up).

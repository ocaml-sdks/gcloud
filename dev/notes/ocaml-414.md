# openapi-gen 2f40a4f and OCaml 4.14 (2026-12-03)

Branch `ocaml-414`, from `main` at `da0c824`. PLAN 6.10's decision of
2026-12-03, as upstream: OCaml 4.14 for `gcloud`, `gcloud-lwt`,
`gcloud-auth-service-account`, the `gcloud-api-*` packages, `gcloud-gen`,
`gcloud-services` and `gcloud-services-lwt`; 5.1 for `gcloud-eio`,
`gcloud-async`, `gcloud-services-eio` and `gcloud-services-async`. Run
unless it says otherwise; live checks in project
`project-b50a3004-66ba-4b4d-83b`, user credentials.

## openapi-gen 2f40a4f

`vendor/OPENAPI_GEN_VERSION` is `2f40a4f` (upstream `main`, pushed; its
CI run 47105556869 green: `native`, `js`, `ocaml-4_14`, read with `gh run
list`/`gh run view`; `91848bc`, the 4.14 commit, had a red run). Moved
with `dev/openapi-gen-pin.sh`; the checkout used here is a worktree of
this machine's openapi-gen clone at that commit
(`~/tmp/openapi-gen-gcloud414`).

What moving needed:

- `Openapi_runtime.rng` is `unit -> Random.State.t`: the five
  `Domain.DLS.get rng` became `rng ()` (`Gcloud_runtime`'s retry jitter,
  `Gcloud_media`'s multipart boundaries, BigQuery's request and job ids,
  Logging's insert ids).
- `Env_api`'s `base_url` is now `GCLOUD_BASE_URL` when set (it was read
  only by `Client.from_env`, which gcloud does not use):
  `Gcloud_runtime.Api` sets it back to `None` after the include, as its
  documentation says ("no default base URL"). Every generated operation
  has its own base URL, so the variable would only have reached
  hand-built operations without one, and `check_plain_http` (which
  assumes no API default) would not have seen it. Checked: an operation
  without base URL, `GCLOUD_BASE_URL` set to a local listener, fails with
  "no base URL" and the listener sees nothing. A choice for the author:
  dropping the override would make `GCLOUD_BASE_URL` a fallback for
  such operations.
- The tests' fake servers ignore `SIGPIPE`. With the new curl backend a
  cancelled download's connection is closed at once, and the fake GCS,
  still writing the body, was killed by `SIGPIPE`: `test_media_lwt` died
  in 6 of 32 runs with 8 in parallel ("download, transcoded" and "gzip
  served as stored", where the client stops reading), 0 of 40 with the
  old pin, 0 of 40 with the signal ignored. The fakes already handled
  `EPIPE`.

Unchanged for gcloud: `API.headers` no longer replacing the body's
`Content-Type` or the `User-Agent` (gcloud's `Api` has no headers; its
`User-Agent` is `API.user_agent`). Logs carry no headers, so a local
listener read them, through the curl backend only, before and after the
move alike:
`my-app/1.0 gcloud-ocaml/dev (OCaml 5.4.0)` with `~user_agent`,
`gcloud-ocaml/dev (OCaml 5.4.0)` without, the JSON body's
`application/json` kept; `test/test_runtime` unchanged.
`Retry.github_classify`/`forbidden_rate_limits`, GraphQL: unused.

### api/

`gen/gen-api.sh`: 589 files changed, all docs. Compared by signature: the
`.ml` and `.mli` files of the 20 packages parsed (compiler-libs), doc
attributes and doc comments dropped, printed again (`Pprintast`): no
difference, `.ml` included (no type, constructor, value or codec
changed; same 1,698 files). With the docs kept (their text trimmed): no
difference either. What changed is the form: doc comments instead of
`[@@ocaml.doc "..."]` where the quotes balance, 2,548 attribute lines to
61. The same on all 523 documents of the Discovery directory, generated
with the old (`da0c824` + `f7cace6`) and the new generator: same files,
same normalised code and docs, same generator reports (580 merge-patch
methods, 1,761 patch types, 24 documents): the generator's other changes
(`""` enum values, unions of one `$ref`, `""`-only alternatives) do not
occur in Discovery documents. The patch constructors' anchors (a
module's `end` line, `gen/src/main.ml`, `insert_items`, which fails
loudly when one is missing) are all found.

### The curl backend

One multi handle per process, driven by a worker thread. The offline
suites pass with it (the token cache with 20 concurrent callers: one
token request; uploads with dropped connections, 503s and lost final
responses); no program hangs at exit (the worker is joined). Live:
below.

## OCaml 4.14

Compiled with the `4.14.2` switch (`--build-dir _build_414`, the
workspace with openapi-gen vendored; then each package alone, below).
What the compiler found, besides `rng`:

- `Mutex` (the threads library's on 4.14):
  - `Gcloud_runtime`'s endpoint registry: a unit chosen by the
    compiler's version (`runtime/compat.ocaml5.ml`, `compat.ocaml4.ml`,
    copied to `compat.ml` by `enabled_if` rules), as upstream's
    `Openapi_runtime.Compat`, which is not exported: `Mutex` on OCaml 5,
    no lock on 4.14, where `gcloud.runtime` must link without threads
    (js_of_ocaml has no `caml_thread_initialize` there). The registry is
    written when the generated libraries are initialised, before any
    thread starts. (Since branch `split-and-fixes`: upstream's
    `Openapi_runtime.lock`, the same choice; gcloud's unit removed.)
  - `gcloud-auth-service-account` (native only: `Mirage_crypto_rng_unix`):
    links `threads.posix` and uses `Mutex.lock`/`unlock` (no
    `Mutex.protect` before 5.1): a real lock on both versions.
- `Filename.temp_dir` (5.1): `gcloud-gen --dune-inc` and the auth tests
  have their own (`Sys.mkdir` of a random name, retried).
- The fake servers (`test/auth`, `test/io`, `test/media`) run in a
  thread instead of a domain, on both versions (they serve the Lwt, Eio
  and Async suites; Eio's and Async's loops release the runtime lock
  while waiting, the suites pass unchanged).
- In tests only: `Map.of_list` (`String_map`, 5.1), `In_channel.input_lines`
  (5.1). The guide's `String_map.of_list` example (`doc/generated-api.md`)
  is now built with `add`, which 4.14 users have.
- `Random` gives other bytes on 4.14 (another generator): the media and
  storage tests' data come from a linear congruential generator, and the
  expected outputs' checksums changed (101 lines, checksums only).
- Nothing else: the 20 API packages, the services and the generator
  compile as they are.

Bounds: `(ocaml (>= 4.14))` for those packages in `dune-project` (the
API packages' stanzas from `gcloud-gen --package`), 5.1 kept for the
Eio and Async ones. The other lower bounds already allow 4.14 (jsont
0.4.0, bytesrw 0.1.0, cmarkit, mirage-crypto-rng 1.2.0: `>= 4.14`;
lwt 5.7.0, ptime, yojson, x509, mirage-crypto-pk, curl 0.10.0, cohttp 6:
older); eio (>= 1.0) and async/core (v0.16) are only in 5.1 packages.
`opam lint`: clean; the `pin-depends` templates as before.

CI (`.github/workflows/ci.yml`, written, not run): `ocaml-4_14` installs
the 4.14 packages with opam with their tests (each built alone,
`dune build -p P @install @runtest`), logs first; `lower-bounds` runs
with 4.14 (those packages) and 5.1 (all); `js` with 4.14 and 5.4.

### Installed in the `4.14.2` switch

`jsont 0.4.0`, `bytesrw 0.4.1`, `cmarkit 0.4.0`, `curl 0.10.1`,
`conf-libcurl 2` (with `--assume-depexts`: opam wants
`libcurl4-gnutls-dev`, `libcurl4-openssl-dev` is installed; opam
recorded a `depext-bypass` for it in that switch). Nothing upgraded or
removed. The `openapi-*` packages are not installed there: built from
the vendored checkout, or installed in a scratch prefix (`OCAMLPATH`).
Not installed: `lwt_ssl` (openapi-lwt-cohttp's dependency for TLS,
whose install would have rebuilt conduit-lwt-unix and cohttp-lwt-unix;
the cohttp tests are plain HTTP). js_of_ocaml there is 6.2.0, older than
openapi-lwt-js's 6.4.0: the js check was not built on 4.14 (left to CI's
`js` job).


The checks: `checks/auth`'s `live_lwt` and `live_eio` are two
executables (the Lwt one builds without Eio), `checks/live_api` builds
its maps with `add`.

## Checks (2026-12-03, final code)

OCaml 5.4 (default switch, dune 3.24), openapi-gen vendored:

- `dune build`, the tests (Lwt, Eio, Async suites, the service layers',
  the generator's), `dune build @doc` (0 warnings), `dune build @fmt`,
  `gen/gen-api.sh` twice (md5 of every file of `api/`, `dune-project`
  and the opam files: identical); `opam lint`: the 30 files pass.
- With the fakes in threads, 8 at once, 24 runs each: `test_media_lwt`,
  `_cohttp`, `_eio`, `_async`, `test_io_lwt`, `_eio`, `_async`,
  `test_auth_lwt`: all pass (before the `SIGPIPE` fix, fakes in domains:
  `test_media_lwt` killed in 6 of 32).
- The test outputs come from `dune build`/`dune build @runtest` (dune
  restores unchanged ones from its cache; `--force` does not rerun
  them): the stress runs above and the `-p` builds in fresh clones ran
  them for certain.
- All documents (`gcloud-scratch/o414/scripts/genall_par.sh`): 523 of 523
  generated, the usual 322 compiled (311 preferred, 11 others with media
  methods), 0 failed; 12 min. Tree deleted.
- Each package alone (`dune build -p P @install @runtest`, release
  profile), in dependency order, in a clean clone of this branch, against
  openapi-gen cloned at `2f40a4f` and the packages before it installed in
  a prefix: all 30 passed.
- Live, both runners: `checks/live`, `checks/auth/live_{lwt,eio}`
  (impersonation and key sections skipped: not set), `checks/live_api`
  (0 failures; 3 min each), `checks/media` (all passed; 35 s and 39 s;
  about 47 s for Lwt on `f7cace6`, from another run's log times: the
  resumable chunks on new connections cost nothing visible), `checks/services/*` (storage with Async too;
  0 failures each; the Pub/Sub publisher and subscriber as before),
  js_of_ocaml under node: `smoke`, `gzip`, `storage_js`, `signing_js`.
  `checks/live_api` ran before its `String_map` change (same maps).

OCaml 4.14 (`4.14.2` switch, dune 3.25):

- The 4.14 packages in the workspace (`--build-dir _build_414
  --only-packages` those): `@install` and `@runtest` pass (the auth,
  io, media (curl and cohttp), service layers' and generator's tests, and
  the guides' snippets).
- Each package alone as above, against a prefix with openapi-runtime,
  openapi-gen, openapi-lwt, openapi-lwt-curl and openapi-lwt-cohttp
  built with 4.14: all 26 passed. Installed files: the same as with 5.4,
  file for file (nothing left out on 4.14).
- 45 other documents (every eighth of the 322, admin `directory_v1`,
  sqladmin `v1beta4` with their patch types, aiplatform `v1` and
  `v1beta1`): compiled.
- `test_media_lwt` 40 times, 8 at once (the fake GCS a systhread): all
  pass.
- The `examples/` built outside the repository against that prefix: the
  four Lwt ones (the two others use Eio).
- The `User-Agent` on the wire: `my-app/1.0 gcloud-ocaml/dev (OCaml
  4.14.2)`.
- Live, Lwt (curl backend): `checks/auth/auth_check`, `checks/live`,
  `checks/auth/live_lwt`, `checks/live_api` (0 failures), `checks/media`
  (all passed, 31 s), `checks/services/*` (0 failures each).

No `gcloud-ocaml-check-*` resource left (topics, subscriptions,
snapshots, secrets global and regional, buckets live and soft-deleted,
Run services, datasets, logs).

Not run: the workflows on GitHub; js_of_ocaml on 4.14 (js_of_ocaml 6.2.0
in that switch); the cohttp backend live; OCaml 5.1.

## For upstream

Nothing blocking.

- `Compat` (per-domain values, the lock) is not exported: gcloud has its
  own copy of the lock part; exporting it (or an `Openapi_runtime.Lock`)
  would serve SDKs on 4.14 and in JavaScript. (Done upstream:
  `Openapi_runtime.lock`, used since `split-and-fixes`.)
- `Env_api`'s `NAME_BASE_URL` now applies to the API's default: an SDK
  whose documentation promises no default base URL has to set
  `base_url` back after the include (gcloud does). Worth a line in
  `Env_api`'s docs next to the `User-Agent` one.
- With one multi handle, a cancelled download closes its connection at
  once: a test server in the same process must ignore `SIGPIPE` (gcloud's
  fakes did not, and died intermittently).

## Public signatures

- Through `Gcloud_runtime` (which includes `Openapi_runtime`): `rng :
  unit -> Random.State.t` (was a `Domain.DLS` key), `Retry.github_classify`
  gone, `Retry.forbidden_rate_limits` new, and upstream's other changes
  of `2f40a4f`; the runners' (`Openapi_http.send ?idempotent`).
- gcloud's own `.mli` files: unchanged (the fakes' are tests').
  `gcloud.runtime` now has a second unit, `Gcloud_runtime__Compat`
  (hidden; removed since, `split-and-fixes`); `gcloud-auth-service-account` links `threads.posix`.

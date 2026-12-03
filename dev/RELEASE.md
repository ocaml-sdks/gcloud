# Releasing 0.1.0

Prepared on branch `release-prep` (2026-12-03); nothing is published. The
GitHub repository `github.com/vouillon/gcloud` is assumed by the opam
files (`dune-project`'s `source`), the README and the guides' links: it
does not exist yet.

## Before the release

1. **Patch constructors** (decided 2026-12-03, PLAN 6.6): a generated patch
   constructor per schema used as a PATCH body (`?field:'a option`:
   omitted, left as is; `None`, set to `null`; `Some v`, set; map members
   with optional values; nested objects their own patch type), taken by
   the PATCH methods; the records for reading unchanged;
   `Gcloud_runtime.with_nulls` kept as an escape hatch. Then rewrite the
   short "Removing members in a patch" section of `doc/generated-api.md`
   (and `doc/examples/generated_api.ml`'s `nulls` region) and the
   `CHANGES.md` line.
2. Decide the open questions below; apply the answers (`gen/apis`,
   `dune-project`, names).
3. With the patch work merged: `dune build`, `dune test`, `dune build @doc`
   (no warning), `dune build @fmt`, `gen/gen-api.sh` twice (no change), and
   each package with opam (CI's `opam-install` job, or locally as below).
4. Run the live checks once more (`dev/README.md`, "Building and
   testing"), and the examples (as below).

## Publishing

1. Create the GitHub repository `vouillon/gcloud` (public, empty), then:

   ```sh
   git remote add origin git@github.com:vouillon/gcloud.git
   git push -u origin release-prep:main
   ```

   Enable Actions; for `spec-update.yml`, "Allow GitHub Actions to create
   and approve pull requests" (Settings, Actions). Wait for CI to pass.
2. Release **openapi-gen** first, to opam-repository (its own procedure:
   tag, `dune-release` or `opam publish`). Until it is there, gcloud can
   only be pinned (as now), and opam-repository refuses `pin-depends`.
3. When it is: remove the pins and require its version:
   - delete `*.opam.template`, set `(openapi-runtime (>= V))` and the like
     in `dune-project` (`dune build` regenerates the opam files);
   - change the `opam pin add ... openapi-gen` steps of
     `.github/workflows/*.yml` and the "openapi-gen" section of
     `dev/README.md` (keep `vendor/openapi-gen` as the development
     checkout; `vendor/OPENAPI_GEN_VERSION` and `dev/openapi-gen-pin.sh`
     then only serve that checkout, or go).
4. Set the date of `## 0.1.0` in `CHANGES.md`, commit, tag and push the tag:

   ```sh
   git tag -a 0.1.0 -m 0.1.0 && git push origin 0.1.0
   ```

5. Publish to opam-repository: `dune-release distrib`, `dune-release
   publish`, `dune-release opam pkg`, `dune-release opam submit` (or
   `opam publish` with the tag's archive), all packages at once, one
   version. Expect review comments on the number of packages (30).

While openapi-gen is not released, the release is pin-only: steps 1 and
4, and the README's `opam pin add -n git+https://github.com/vouillon/gcloud.git`
(which pins openapi-gen through `pin-depends`).

## Which packages could go to opam-repository

None before openapi-gen: every package depends on `openapi-runtime`
(through `gcloud`). After it:

- now: `gcloud`, `gcloud-lwt`, `gcloud-eio`, `gcloud-async`,
  `gcloud-auth-service-account`, `gcloud-gen`, and the API packages the
  layers use or that are small and stable (`gcloud-api-storage`,
  `-pubsub`, `-secretmanager`, `-bigquery`, `-logging`, `-iamcredentials`,
  `-sts`, `-iam`, `-cloudresourcemanager`, `-run`, `-discovery`);
- with the patch constructors in: everything else, the service layers
  included (`gcloud-services*`: their interfaces would change with them);
- to discuss with opam-repository's maintainers: `gcloud-api-compute`
  (90 MB installed, 250,000 lines; a minute of CPU to build), and the
  weekly regeneration (a release of every API package for each spec
  update is not reasonable: release when the generator or an API the
  layers use changes, as smaws' DECISIONS §4.3 recommends).

## Open decisions (recommendations)

1. **OCaml lower bound.** Now 5.1, the bound of every `openapi-*`
   package. Upstream (decided 2026-12-03, on a branch, not pushed):
   openapi-gen will support 4.14 on the Lwt side only (`openapi-runtime`,
   `openapi-gen`, generated code, `openapi-lwt` with its curl, cohttp and
   js backends); `openapi-async` and `openapi-eio` stay at 5.1. The
   matching target here: 4.14 for `gcloud`, `gcloud-lwt`,
   `gcloud-auth-service-account`, the `gcloud-api-*` packages,
   `gcloud-gen`, `gcloud-services` and `gcloud-services-lwt`; 5.1 for
   `gcloud-async`, `gcloud-eio`, `gcloud-services-async` and
   `gcloud-services-eio`. The packages shared by all runners (`gcloud`,
   `gcloud-services`, the generated APIs) must then compile with 4.14
   although Eio and Async users are on 5.x, and CI needs a 4.14 job for
   that set. What stands in the way, for that set only (found by comparing
   the uses of the standard library with OCaml 4.14.1's interfaces, the
   `eliom` switch; not compiled with 4.14; nothing rewritten):
   - `Domain.DLS.get rng` (`Openapi_runtime.rng`, a `Domain.DLS` key),
     five uses: `runtime/gcloud_runtime.ml` (retry jitter),
     `runtime/media/gcloud_media.ml` (multipart boundaries),
     `services/bigquery/gcloud_bigquery.ml` (two: request and job ids),
     `services/logging/gcloud_logging.ml` (insert ids). Upstream will stop
     exposing `Domain.DLS` (likely `val rng : unit -> Random.State.t`):
     they become `rng ()` when the pin moves;
   - `Mutex` from the standard library (5.0; in the `threads` library in
     4.14): `runtime/gcloud_runtime.ml`; `Mutex.protect` (5.1):
     `runtime/auth/service_account/gcloud_auth_service_account.ml`;
   - `Filename.temp_dir` (5.1): `gen/src/main.ml` (`--dune-inc`),
     `test/auth/auth_scenarios.ml`;
   - the tests' fake servers run in a `Domain` (`Domain.spawn`/`join`:
     `test/auth/fake_server.ml`, `test/io/fake_api.ml`,
     `test/media/fake_gcs.ml`, which also uses `Mutex.protect`): threads
     instead (they serve the Lwt tests too);
   - dependencies of that set: jsont, bytesrw, lwt, logs, cmarkit,
     mirage-crypto-rng ≥ 4.14; ptime, yojson, x509, mirage-crypto-pk,
     curl, cohttp-lwt-unix older; js_of_ocaml ≥ 6.4 (4.14 supported).
   Recommendation: 5.1 for 0.1.0 unless the upstream branch lands first;
   then 4.14 for that set, with the 4.14 CI job.
2. **Repository and package names.** `github.com/vouillon/gcloud`
   (assumed, by analogy with `vouillon/cloudflare`); packages `gcloud`,
   `gcloud-<runner>`, `gcloud-services*`, `gcloud-gen`, and
   `gcloud-api-<api>` with a library per version (`gcloud-api-storage.v1`).
   PLAN 6.3 asked whether generated packages should be named
   `google-api-*`, since Workspace APIs are not "Cloud": recommendation:
   keep `gcloud-api-*` (one prefix; the Workspace APIs are not packaged)
   and check that no opam package uses the `gcloud` prefix (none on
   2026-12-01, PLAN §1).
3. **Which APIs are packaged.** Now 20 (the table below): the 12 the
   runtime, checks and layers use, and 8 widely used, small to mid-size
   ones. "Reasonable" here: the generated code at most about 500,000
   lines and a clone under about 10 MB (CI builds everything on each
   push). Before: 371,017 lines, a 6.6 MB clone; after: 448,916 lines,
   8.2 MB. Recommendation: add AI Platform (Vertex AI; 190,000 lines,
   about 67 MB installed) as soon as server-sent events work (its
   streaming methods are what people call), and Service Usage, Cloud SQL
   Admin, GKE, Spanner, DNS, Translation and Vision if the budget above
   is raised; adding one is a line in `gen/apis` and `gen/update-spec.sh
   REV`.
4. **License.** ISC, as the sibling projects (`LICENSE.md`). The Discovery
   documents in `gen/spec` are Google's (discovery-artifact-manager is
   Apache-2.0, assumed from its repository, not re-read); the conformance
   vectors in `test/services/storage` are Apache-2.0 (their dune file says
   so). Recommendation: keep ISC; say in the opam descriptions nothing
   more than the README does.
5. **`gcloud-gen`'s data files.** Shipped in the package
   (`share/gcloud-gen`: `pages.json` 20 kB, 201 annotation files, 5.6 MB),
   so that a binding generated on demand has typed operations and plain
   members as the packaged ones do. Alternatives: a separate data package
   (`gcloud-gen-data`, updated with the specs), or a download at
   generation time. Recommendation: ship them, as now (5.7 MB is less
   than one API package).
6. **Services packaging.** `gcloud-services` holds the five layers and
   depends on six API packages (about 33 MB installed). Recommendation:
   keep it for 0.1.0; split per service (`gcloud-services-storage`, ...)
   only if users ask.

## Sizes

Packaged (installed with `dune install`, release profile, `lib` and
`doc`; lines of committed, formatted code):

| Package | Lines | Installed |
|---|---:|---:|
| `gcloud-api-artifactregistry` | 12,533 | 6.4 MB |
| `gcloud-api-bigquery` | 29,404 | 12.2 MB |
| `gcloud-api-cloudfunctions` | 5,878 | 2.7 MB |
| `gcloud-api-cloudkms` | 14,567 | 6.1 MB |
| `gcloud-api-cloudresourcemanager` | 8,882 | 4.3 MB |
| `gcloud-api-cloudscheduler` | 2,461 | 1.4 MB |
| `gcloud-api-cloudtasks` | 4,145 | 2.0 MB |
| `gcloud-api-compute` | 248,601 | 87.9 MB |
| `gcloud-api-datastore` | 7,606 | 3.3 MB |
| `gcloud-api-discovery` | 1,772 | 1.0 MB |
| `gcloud-api-firestore` | 14,107 | 6.2 MB |
| `gcloud-api-iam` | 15,090 | 6.9 MB |
| `gcloud-api-iamcredentials` | 856 | 0.7 MB |
| `gcloud-api-logging` | 21,274 | 9.5 MB |
| `gcloud-api-monitoring` | 16,602 | 7.4 MB |
| `gcloud-api-pubsub` | 7,519 | 3.3 MB |
| `gcloud-api-run` | 20,658 | 9.2 MB |
| `gcloud-api-secretmanager` | 4,265 | 2.0 MB |
| `gcloud-api-storage` | 11,233 | 5.0 MB |
| `gcloud-api-sts` | 1,463 | 0.9 MB |
| `gcloud`, runners, auth, services, gen | | 12 MB (`gcloud-gen`: 6.6 MB binary, 5.7 MB data) |

Candidates not packaged (generated from the Discovery directory of
2026-12-01 with the current generator and formatted; installed size
estimated from the lines, 0.45 kB a line plus 0.3 MB, 0.36 kB a line for
the largest, as measured above; not built):

| API | Lines | Installed (estimate) |
|---|---:|---:|
| aiplatform v1 | 191,544 | 67 MB |
| container v1 | 29,792 | 13 MB |
| sqladmin v1 | 24,485 | 11 MB |
| spanner v1 | 22,030 | 10 MB |
| dataproc v1 | 34,800 | 16 MB |
| vision v1 | 27,616 | 12 MB |
| dataflow v1b3 | 21,626 | 10 MB |
| redis v1 | 18,178 | 8 MB |
| bigtableadmin v2 | 15,111 | 7 MB |
| cloudbuild v1 | 12,972 | 6 MB |
| serviceusage v1 | 12,153 | 6 MB |
| dns v1 | 9,240 | 4 MB |
| eventarc v1 | 9,053 | 4 MB |
| composer v1 | 7,843 | 4 MB |
| translate v3 | 7,465 | 4 MB |
| cloudbilling v1 | 6,267 | 3 MB |
| memcache v1 | 4,973 | 3 MB |
| speech v1 | 3,925 | 2 MB |
| iap v1 | 3,628 | 2 MB |
| workflowexecutions v1 | 2,890 | 2 MB |
| texttospeech v1 | 2,497 | 1 MB |
| workflows v1 | 2,017 | 1 MB |
| billingbudgets v1 | 1,602 | 1 MB |
| apikeys v2 | 1,330 | 1 MB |

## Checked for this release (2026-12-03)

- Each package built alone (`dune build -p PACKAGE @install @runtest`,
  release profile) in a clean clone of the branch, in dependency order,
  against openapi-gen cloned from GitHub at the pinned commit and the
  packages before it installed in a prefix (no opam switch was created):
  all 30 passed, tests included. `opam lint`: all 30 opam files pass.
- In a fresh clone against that prefix (no vendored checkout), the
  development build: `dune build` (but for the js checks, which need
  `openapi-lwt-js`, not in the prefix), `dune test`, `dune build @fmt`,
  `gen/gen-api.sh` (no change), `dune build @doc`: 7 warnings, references
  to `Openapi_runtime` that do not resolve against an installed
  openapi-runtime (no odoc files); 0 with openapi-gen vendored (CI's
  setting), dune's cache off.
- Not verified: opam itself (`pin-depends`, the README's two-line
  install): no opam switch was created; OCaml 5.1 (only 5.4 was used);
  the workflows on GitHub (parsed as YAML only: no actionlint, and
  yamllint is broken here).
- The examples built outside the repository against that prefix, and
  `examples/generate_api` generated its binding with the installed
  `gcloud-gen` (its data found in `share/gcloud-gen`).
- The examples run once, live, in the check project with user
  credentials: buckets listed; a 3 MiB file uploaded, listed, downloaded
  and compared, the bucket deleted; 5 messages published and received,
  the topic and subscription deleted; a BigQuery query on a public dataset
  into typed rows (5 MB processed); a secret written, read and deleted; log
  entries written through the Logs reporter, read back 20 s later, the log
  deleted; the enabled services listed with the on-demand Service Usage
  binding. No `gcloud-ocaml-check-*` resource left (buckets, topics,
  subscriptions, secrets, logs, datasets).
- Not run: the workflows on GitHub (their commands were run locally,
  but the opam pins and installs, which would change the switch);
  `live.yml` (needs the Workload Identity Federation setup).

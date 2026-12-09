# Releasing 0.1.0

Prepared on branch `release-prep` (2026-12-03), since merged: all the
work below is on `main`, pushed, with CI passing on GitHub; no version
is tagged or published. The release waits for openapi-gen's own 0.1.0
and for protojson-jsont's first release.
The GitHub repository is `github.com/ocaml-sdks/gcloud` (transferred on
2026-12-03; the old URL redirects): the opam files
(`dune-project`'s `source`), the README and the guides' links name it.

## Before the release

1. **Patch constructors** (decided 2026-12-03, PLAN 6.6): done on branch
   `patch-constructors` (`dev/notes/patch-constructors.md`): generated per
   schema used as a merge-patch body, taken by those PATCH methods; the
   guide's "Patches" section and `CHANGES.md` rewritten; the Storage
   layer's interface unchanged; merged.
   openapi-gen `2f40a4f` and OCaml 4.14 for the Lwt side: done on branch
   `ocaml-414` (`dev/notes/ocaml-414.md`); merged.
   openapi-gen `07887a9` (the runtime split, upstream's fixes for dot
   segments and the transport's logging, the `ocaml-sdks` URLs) and
   gcloud's own (names with dot segments, `flush` semantics, located
   clients' endpoints, UTF-8 in log entries, read-only members of
   patches): done on branch `split-and-fixes`; merged.
   openapi-gen `a3214d6` (branch `release-0.1.0`): upstream's merge-patch
   constructors replace gcloud's own (`dev/notes/patch-constructors.md`);
   merged. openapi-gen `834216d` (on `main` and `release-0.1.0`; `236c149`
   with gen/test/oneof declared as openapi-gen's): the read-only paths
   computed by the generator (no public `patch_read_only`), and oneof
   groups as unions (`x-oneof`, `dev/notes/oneof.md`); merged. Then
   openapi-gen `53389ad` (its 0.1.0 candidate: the graphql packages moved
   out, nothing gcloud uses changed). Then openapi-gen `78bc31d` (upstream
   `main`; branch `pin-move`, `dev/openapi-gen-pin.sh` run once the commit
   was on GitHub: no change from the hand-made pin): path parameters with
   a default optional (Gmail's `?user_id`), base64 decoded strictly,
   libcurl's compressed responses in `run` only, URLs' userinfo redacted
   in logs and errors, `Client.with_auth` and client headers (not used
   here yet). Then openapi-gen `bb8f151` (branch `graphql-pacing`, to be
   upstream's `main`; `dev/openapi-gen-pin.sh`): credentials providers,
   which the runners use (`dev/notes/port.md`, "Credentials providers"),
   `Profile.path_encoder` and `path_strict` (not used then; the Firestore
   API's since, `dev/notes/services-firestore.md`), operations'
   `mutation` for pacing. Then openapi-gen `a8b2fe4` (upstream `main`;
   `dev/openapi-gen-pin.sh`): error messages in plain text
   (`json_error`, which gcloud's own renderings now use too) and
   `Client.with_base_url`, which media exchanges use (`dev/notes/port.md`,
   "openapi-gen a8b2fe4"). Then openapi-gen `f1b292b` (upstream `main`;
   `dev/openapi-gen-pin.sh`, branch `pin-f1b`): an acronym with a
   one-letter suffix stays one word in snake-cased names, which renames
   six members of Compute (`i_pv4_range` to `ipv4_range`, `external_i_ps`
   to `external_ips`: `dev/notes/compute.md`, "Names"), nothing else of
   the packaged APIs. Then openapi-gen `7668ce7` (upstream `main`;
   `dev/openapi-gen-pin.sh`, branch `pin-766`): the acronym rule narrowed
   to a plural `s` or a version `v` (no name of the packaged APIs
   changes; `dev/notes/compute.md`, "Names"), the "do not edit" notice
   a plain comment out of the documentation, and the groups' pages
   without a doc comment on their aliases. gcloud's own headers follow:
   one notice per generated file (the main modules' added), none in the
   rendered pages; the aliases to resources without a doc comment (the
   lists show each resource's first paragraph), those without methods
   given one.
   When openapi-gen tags 0.1.0: move the pin to the tag
   (`dev/openapi-gen-pin.sh`), regenerate, and run 3 and 4.
2. The open questions below are decided (license, names, OCaml bounds,
   the clone budget, and, on 2026-12-05, which APIs are packaged: only
   those the service layers use, decision 3).
3. With the patch work merged: `dune build`, `dune test`, `dune build @doc`
   (no warning), `dune build @fmt`, `gen/gen-api.sh` twice (no change), and
   each package with opam (CI's `opam-install` job, or locally as below).
4. Run the live checks once more (`dev/README.md`, "Building and
   testing"), and the examples (as below).

## Publishing

1. Done: `main` is pushed to `ocaml-sdks/gcloud` and CI passes there.
   Not checked: for `spec-update.yml`, "Allow GitHub Actions to create
   and approve pull requests" (Settings, Actions); `live.yml` has never
   run (it needs the Workload Identity Federation setup).
2. Release **openapi-gen** and **protojson-jsont** first, to
   opam-repository (their own procedures: tag, `dune-release` or `opam
   publish`). Until they are there, gcloud can only be pinned (as now),
   and opam-repository refuses `pin-depends`.
3. When they are: remove the pins and require their versions:
   - delete `*.opam.template`, set `(openapi-runtime (>= V))`,
     `(protojson-jsont (>= W))` and the like in `dune-project` (`dune
     build` regenerates the opam files);
   - change the `opam pin add ... openapi-gen` and `opam pin add ...
     protojson-jsont` steps of `.github/workflows/*.yml` and the
     "openapi-gen and protojson-jsont" section of `dev/README.md` (keep
     `vendor/openapi-gen` and `vendor/protojson-jsont` as the development
     checkouts; `vendor/*_VERSION`, `dev/openapi-gen-pin.sh` and
     `dev/protojson-jsont-pin.sh` then only serve them, or go).
4. Set the date of `## 0.1.0` in `CHANGES.md`, commit, tag and push the tag:

   ```sh
   git tag -a 0.1.0 -m 0.1.0 && git push origin 0.1.0
   ```

5. Publish to opam-repository: `dune-release distrib`, `dune-release
   publish`, `dune-release opam pkg`, `dune-release opam submit` (or
   `opam publish` with the tag's archive), all packages at once, one
   version: 19 packages (34 until the packaging decision of 2026-12-05).

While openapi-gen and protojson-jsont are not released, the release is
pin-only: steps 1 and 4, and the README's `opam pin add -n
git+https://github.com/ocaml-sdks/gcloud.git` (which pins them through
`pin-depends`).

## Which packages could go to opam-repository

None before openapi-gen and protojson-jsont: every package depends on
`openapi-runtime` and `protojson-jsont` (through `gcloud`). After them:

- all 19 (since 2026-12-05, decision 3): `gcloud`, `gcloud-lwt`,
  `gcloud-eio`, `gcloud-async`, `gcloud-auth-service-account`,
  `gcloud-auth-consent`, `gcloud-gen`, the eight API packages the layers
  use (`gcloud-api-storage`, `-pubsub`, `-secretmanager`, `-bigquery`,
  `-logging`, `-iamcredentials`, `-firestore`, `-datastore`: 95,000 lines,
  about 42 MB installed) and the service layers (`gcloud-services*`, with
  the patch constructors in);
- no API package to discuss any more: Compute's (90 MB installed,
  250,000 lines) and the 14 others are generated by their users;
- the weekly regeneration: a release of every API package for each spec
  update is not reasonable; release when the generator or an API the
  layers use changes, as smaws' DECISIONS §4.3 recommends.

## Open decisions (recommendations)

1. **OCaml lower bound.** Decided 2026-12-03 and done (branch `ocaml-414`,
   `dev/notes/ocaml-414.md`), as openapi-gen (`2f40a4f`): OCaml 4.14 for
   `gcloud`, `gcloud-lwt`, `gcloud-auth-service-account`, the
   `gcloud-api-*` packages, `gcloud-gen`, `gcloud-services` and
   `gcloud-services-lwt`; 5.1 for `gcloud-eio`, `gcloud-async`,
   `gcloud-services-eio` and `gcloud-services-async` (`openapi-eio`'s and
   `openapi-async`'s bound). The packages shared by all runners compile
   with both; CI's `ocaml-4_14` job installs the 4.14 ones with their
   tests, `lower-bounds` runs with 4.14 and 5.1, `js` with 4.14 and 5.4.
   On 4.14, `gcloud.runtime`'s endpoint registry has no lock (written at
   initialisation; `Mutex` is the threads library's there, which
   js_of_ocaml cannot link).
2. **Repository and package names.** `github.com/ocaml-sdks/gcloud`
   (the organization of openapi-gen, 2026-12-03); packages `gcloud`,
   `gcloud-<runner>`, `gcloud-services*`, `gcloud-gen`, and
   `gcloud-api-<api>` with a library per version (`gcloud-api-storage.v1`).
   PLAN 6.3 asked whether generated packages should be named
   `google-api-*`, since Workspace APIs are not "Cloud". Decided
   (2026-12-04): same project, same names; the Workspace APIs were
   `gcloud-api-gmail`, `gcloud-api-sheets`, `gcloud-api-drive` (packaged
   on branch `workspace`, `dev/notes/workspace.md`; generated by users
   since 2026-12-05, decision 3), with `gcloud-auth-consent` for users'
   consent, which stays. No opam package used the
   `gcloud` prefix on 2026-12-01 (PLAN §1).
3. **Which APIs are packaged.** Decided 2026-12-05 (the maintainer):
   generation-first, in 0.1.0. Google publishes about 520 Discovery
   documents (311 preferred versions): there cannot be a package per API,
   and any line drawn among them is arbitrary. So the API packages are
   the eight the service layers depend on (`gcloud-api-storage`,
   `-pubsub`, `-secretmanager`, `-bigquery`, `-logging`,
   `-iamcredentials`, `-firestore`, `-datastore`; Vertex AI's 12 methods
   are a subset inside `gcloud-services`); every other API, the 15
   packaged until then included (Compute, Cloud Run, IAM, STS, Resource
   Manager, Cloud KMS, Cloud Tasks, Cloud Scheduler, Cloud Functions,
   Monitoring, Artifact Registry, Discovery, Gmail, Sheets, Drive), is
   generated in the user's project by `gcloud-gen`, normally the methods
   it calls (`doc/generating.md`, `dev/notes/subset.md`), with the data
   that makes a generated binding as good as a packaged one (the
   annotations of all 311 preferred versions, `pages.json`) shipped in
   `gcloud-gen`. Packages: 34 to 19; committed generated code: 506,693
   to 165,213 lines (`api/` 491,843 to 94,817; the private subsets of
   `test/apis/`, 55,546; Vertex AI's, 14,850); `gen/spec`: 12.5 to 3.7 MB.
   This repository's tests, checks and guides' examples that call a
   dropped API share a private library of the methods they call
   (`gen/subsets`, `test/apis/`); CI's `whole-apis` job generates the
   dropped APIs whole, and AI Platform, and compiles them, so that the
   generator stays tested on large APIs. Before this, the packaged set
   had grown to 23 (Gmail, Sheets and Drive added on branch `workspace`,
   2026-12-04), within a budget of about 500,000 lines of generated code
   and a 12 MB clone.
4. **License.** Decided (2026-12-04): ISC, as the sibling projects (`LICENSE.md`). The Discovery
   documents in `gen/spec` are Google's (discovery-artifact-manager is
   Apache-2.0, assumed from its repository, not re-read), those of
   `gen/subsets` pruned (`aiplatform.v1.json` for the Vertex AI layer,
   and the private subsets'; the README says so), and so are the pruned
   ones of `examples/generate_subset` and `examples/workspace`; the conformance
   vectors in `test/services/storage` are Apache-2.0 (their dune file says
   so). Recommendation: keep ISC; say in the opam descriptions nothing
   more than the README does.
5. **`gcloud-gen`'s data files.** Shipped in the package
   (`share/gcloud-gen`: `pages.json` 20 kB, 201 annotation files, 5.6 MB),
   so that a binding generated on demand has typed operations and plain
   members as the packaged ones do. Alternatives: a separate data package
   (`gcloud-gen-data`, updated with the specs), or a download at
   generation time. Recommendation: ship them, as now (5.7 MB is less
   than one API package); since 2026-12-05 they are what most APIs'
   bindings are made with (decision 3).
6. **Services packaging.** `gcloud-services` holds the eight layers and
   depends on eight API packages (about 42 MB installed: Firestore's,
   6.2 MB, and Datastore's, 3.3 MB, added on 2026-12-04). The Vertex AI
   layer (2026-12-05) brings no API package: it holds its own subset of
   `aiplatform:v1` (`gcloud-services.vertexai.api`, the twelve methods it
   uses, 14,858 lines generated from a pruned Discovery document), which
   installs as 6.2 MB, the layer 0.7 MB (`gcloud-services` itself: 7.5 MB,
   `lib`, release profile), against 170,000 lines and 75 MB of build
   artifacts for the whole API. Recommendation: keep it for 0.1.0; split
   per service (`gcloud-services-storage`, ...) only if users ask.

## Sizes

Packaged (installed with `dune install`, release profile, `lib` and
`doc`; lines of committed, formatted code):

| Package | Lines | Installed |
|---|---:|---:|
| `gcloud-api-bigquery` | 29,404 | 12.2 MB |
| `gcloud-api-datastore` | 7,606 | 3.3 MB |
| `gcloud-api-firestore` | 14,107 | 6.2 MB |
| `gcloud-api-iamcredentials` | 856 | 0.7 MB |
| `gcloud-api-logging` | 21,274 | 9.5 MB |
| `gcloud-api-pubsub` | 7,519 | 3.3 MB |
| `gcloud-api-secretmanager` | 4,265 | 2.0 MB |
| `gcloud-api-storage` | 11,233 | 5.0 MB |
| `gcloud`, runners, auth, services, gen | | 12 MB (`gcloud-gen`: 6.6 MB binary, 5.7 MB data), before the Vertex AI layer, which adds 6.9 MB (6.2 MB its subset of `aiplatform:v1`, 14,858 lines) |

Until 2026-12-05 (decision 3), 15 more API packages, now generated by
their users: `gcloud-api-compute` (248,601 lines, 87.9 MB installed),
`-run` (20,658, 9.2 MB), `-sheets` (23,564, 10.9 MB estimated),
`-monitoring` (16,602, 7.4 MB), `-iam` (15,090, 6.9 MB), `-cloudkms`
(14,567, 6.1 MB), `-drive` (12,586, 6.0 MB estimated),
`-artifactregistry` (12,533, 6.4 MB), `-cloudresourcemanager` (8,882,
4.3 MB), `-gmail` (7,479, 3.7 MB estimated), `-cloudfunctions` (5,878,
2.7 MB), `-cloudtasks` (4,145, 2.0 MB), `-cloudscheduler` (2,461,
1.4 MB), `-discovery` (1,772, 1.0 MB), `-sts` (1,463, 0.9 MB). The
private subsets this repository's tests and checks use instead
(`test/apis/`, not installed): Compute's 25 methods 22,287 lines, Sheets'
5 methods 21,219 (`batchUpdate`'s request reaches most schemas), Run's 6
5,798, Drive's 5 3,293, Discovery's 2 1,760, Gmail's 4 833, Resource
Manager's 1 356.

Other APIs, generated whole (from the Discovery directory of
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

## Checked after the packaging decision (2026-12-05, branch `trim-packages`)

- 5.4: `dune build @install @runtest @fmt` (fresh build directory, cache
  off, `TERM=dumb`, `--force`), `@doc` with 0 warnings (openapi-gen
  vendored), `gen/gen-api.sh` (no change; the eight packages' `api/` and
  documents byte-identical to before), `opam lint` (19 files pass).
- Each of the 19 packages alone (`dune build -p PACKAGE @install
  @runtest`) from a `git archive` of the branch, dependencies from a
  prefix (openapi-gen cloned at the pin, then the packages in order): all
  pass; the tests of `gcloud-lwt` (`test_io_lwt`, `test_workspace_lwt`),
  `gcloud-eio`, `gcloud-async` (`test_io_*`) and `gcloud-services`
  (`test_runtime`) ran, with the private subsets of `test/apis/` compiled
  in that build.
- 4.14.2: `OCAML_414` and the eight API packages, `dune build -p`,
  `@install @runtest` (openapi-gen vendored): pass.
- The examples outside the repository against the prefix: `examples/`,
  `generate_api`, `generate_subset` and `workspace` (the pruned documents
  fetched again by the installed `gcloud-gen`: the same bytes).
- `dev/whole-apis.sh`: the 16 API versions generate and compile (88 s,
  4 jobs); `dev/subset-check.sh`: 28 subsets, nothing differing in code
  or missing, all compiled.
- Live, in the check project: `checks/compute` (Lwt), `checks/live_api`
  (Lwt and Eio), `checks/live` (Eio): 0 failures, nothing left. `checks/workspace`
  (Lwt, run by the owner with a new consent on 2026-12-09, the flow
  on `openapi-oauth2`, Sheets and
  Drive included): all passed, its two files deleted.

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
- Not verified then, covered since by CI on GitHub (2026-12-04): opam
  installs through the pins (`opam-install`, `opam-alone`), OCaml 5.1 and
  4.14, the lower bounds, `ci.yml` itself. `spec-update.yml` has run
  since (2026-12-07, its pull request opened); `live.yml` has not.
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

# Releasing 0.1.0

Prepared on branch `release-prep` (2026-12-03), since merged: all the
work below is on `main`, pushed, with CI passing on GitHub; no version
is tagged or published. The release waits for openapi-gen's own 0.1.0.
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
   openapi-gen `07887a9` (the runtime split, review 2's upstream fixes,
   the `ocaml-sdks` URLs) and the fixes of the second review: done on
   branch `split-and-fixes` (`dev/notes/review.md`, "Review 2"); merged.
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
   to `external_ips`: `dev/notes/compute.md`, finding 4), nothing else of
   the packaged APIs. Then openapi-gen `7668ce7` (upstream `main`;
   `dev/openapi-gen-pin.sh`, branch `pin-766`): the acronym rule narrowed
   to a plural `s` or a version `v` (no name of the packaged APIs
   changes; finding 4), the "do not edit" notice a plain comment out of
   the documentation, and the groups' pages without a doc comment on
   their aliases. gcloud's own headers follow: one notice per generated
   file (the main modules' added), none in the rendered pages; the
   aliases to resources without a doc comment (the lists show each
   resource's first paragraph), those without methods given one.
   When openapi-gen tags 0.1.0: move the pin to the tag
   (`dev/openapi-gen-pin.sh`), regenerate, and run 3 and 4.
2. The open questions below are decided (license, names, OCaml bounds,
   the clone budget); what remains open is which further APIs to package.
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
   version. Expect review comments on the number of packages (34).

While openapi-gen is not released, the release is pin-only: steps 1 and
4, and the README's `opam pin add -n git+https://github.com/ocaml-sdks/gcloud.git`
(which pins openapi-gen through `pin-depends`).

## Which packages could go to opam-repository

None before openapi-gen: every package depends on `openapi-runtime`
(through `gcloud`). After it:

- now: `gcloud`, `gcloud-lwt`, `gcloud-eio`, `gcloud-async`,
  `gcloud-auth-service-account`, `gcloud-auth-consent`, `gcloud-gen`, and the API packages the
  layers use or that are small and stable (`gcloud-api-storage`,
  `-pubsub`, `-secretmanager`, `-bigquery`, `-logging`, `-iamcredentials`,
  `-sts`, `-iam`, `-cloudresourcemanager`, `-run`, `-discovery`);
- with the patch constructors in: everything else, the service layers
  included (`gcloud-services*`; the constructors did not change their
  interfaces, only the Storage layer's implementation);
- to discuss with opam-repository's maintainers: `gcloud-api-compute`
  (90 MB installed, 250,000 lines; a minute of CPU to build), and the
  weekly regeneration (a release of every API package for each spec
  update is not reasonable: release when the generator or an API the
  layers use changes, as smaws' DECISIONS §4.3 recommends).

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
   (2026-12-04): same project, same names; the Workspace APIs are
   `gcloud-api-gmail`, `gcloud-api-sheets`, `gcloud-api-drive` (packaged
   on branch `workspace`, `dev/notes/workspace.md`), with
   `gcloud-auth-consent` for users' consent. No opam package used the
   `gcloud` prefix on 2026-12-01 (PLAN §1).
3. **Which APIs are packaged.** Now 23 (the table below; Gmail, Sheets
   and Drive added on branch `workspace`, 2026-12-04: generated code
   444,926 to 488,555 lines, the clone's pack 10.30 to 10.79 MB, over
   the 10 MB below, which `main` already passed; decided 2026-12-04:
   the budget is raised to 12 MB). Before them, 20: the 12 the
   runtime, checks and layers use, and 8 widely used, small to mid-size
   ones. "Reasonable" here: the generated code at most about 500,000
   lines and a clone under about 10 MB (12 MB since 2026-12-04; CI builds everything on each
   push). Before: 371,017 lines, a 6.6 MB clone; after: 448,916 lines,
   8.2 MB. Recommendation: add AI Platform (Vertex AI; 190,000 lines,
   about 67 MB installed) as soon as server-sent events work (its
   streaming methods are what people call), and Service Usage, Cloud SQL
   Admin, GKE, Spanner, DNS, Translation and Vision if the budget above
   is raised; adding one is a line in `gen/apis` and `gen/update-spec.sh
   REV`.
4. **License.** Decided (2026-12-04): ISC, as the sibling projects (`LICENSE.md`). The Discovery
   documents in `gen/spec` are Google's (discovery-artifact-manager is
   Apache-2.0, assumed from its repository, not re-read), one of them
   pruned (`aiplatform.v1.json`, for the Vertex AI layer; the README says
   so), and so is the pruned one of `examples/generate_subset`; the conformance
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
| `gcloud-api-drive` | 12,586 | 6.0 MB (estimate) |
| `gcloud-api-firestore` | 14,107 | 6.2 MB |
| `gcloud-api-gmail` | 7,479 | 3.7 MB (estimate) |
| `gcloud-api-iam` | 15,090 | 6.9 MB |
| `gcloud-api-iamcredentials` | 856 | 0.7 MB |
| `gcloud-api-logging` | 21,274 | 9.5 MB |
| `gcloud-api-monitoring` | 16,602 | 7.4 MB |
| `gcloud-api-pubsub` | 7,519 | 3.3 MB |
| `gcloud-api-run` | 20,658 | 9.2 MB |
| `gcloud-api-secretmanager` | 4,265 | 2.0 MB |
| `gcloud-api-sheets` | 23,564 | 10.9 MB (estimate) |
| `gcloud-api-storage` | 11,233 | 5.0 MB |
| `gcloud-api-sts` | 1,463 | 0.9 MB |
| `gcloud`, runners, auth, services, gen | | 12 MB (`gcloud-gen`: 6.6 MB binary, 5.7 MB data), before the Vertex AI layer, which adds 6.9 MB (6.2 MB its subset of `aiplatform:v1`, 14,858 lines) |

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
- Not verified then, covered since by CI on GitHub (2026-12-04): opam
  installs through the pins (`opam-install`, `opam-alone`), OCaml 5.1 and
  4.14, the lower bounds, `ci.yml` itself. Still not run: `spec-update.yml`
  and `live.yml`.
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

# Generator pass 2 (2026-12-03)

Branch `generator-pass-2`, from `main` at `4a6ff4e`, `main` merged again
at `0c81512` (the BigQuery and Logging layers). The problems the three
first service layers found (`services-{storage,pubsub,secretmanager}.md`,
"Problems found") and the move to `openapi-gen` `f7cace6`. Run unless it
says otherwise; live checks in project `project-b50a3004-66ba-4b4d-83b`,
user credentials.

## openapi-gen f7cace6

`vendor/OPENAPI_GEN_VERSION` is `f7cace6` (upstream `main`, pushed, CI
green; the symlink's target is this machine's checkout,
`~/tmp/openapi-gen-gcloud2` here: the main tree's checkout must be moved
to `f7cace6` when this branch is merged). Read against `CHANGES.md` and
the code (`git diff 92e35c2..f7cace6`): as reported.

Moving needed nothing: `dune build`, the tests and `api/` (byte for byte)
were unchanged on the new pin before any gcloud change, but for the
`path_reserved` line of `test/test_runtime.expected` (upstream's rule
changed). `Profile.t.libraries` comes from `Profile.default`; `Log.Response`'s
`cached` is not matched by gcloud; the Loop's `once ~received` and `L.run`
are only used inside the runners.

Workarounds removed (commit `5da678f`), each against its test:

- **`Gcloud_runtime.path_reserved`**: upstream's keeps the same characters
  (`A-Za-z0-9`, `-._~`, `!$&'()*+,;=`, `:`, `@`, `/`) and encodes the rest,
  `%`, `?`, `#`, `[`, `]` included: compared character by character, and
  by `test/test_runtime` (same six outputs as gcloud's). The shadow is
  gone. The live Pub/Sub name check (`checks/live_api`, "names") keeps
  three encodings: `path_reserved` (topic id `r+s~t%41` created as asked,
  Lwt and Eio, the cohttp backend now sending the target as built),
  upstream's old rule written out in the check (`r%2Bs~t%41`, another
  topic), verbatim (`r+s~tA`, another).
- **`Gcloud_runtime.Uint32`** (`of_int_exn`) and the `uint32` format
  case: upstream has `Uint32.of_int_exn`; `Profile_google.formats` ends
  with `Profile.standard_formats_in ~runtime:"Gcloud_runtime"` (date-time,
  date, uint32, unix-time: no Discovery document uses `unix-time`).
  `api/` regenerates byte for byte.
- **The 403 bypass**: `Retry.classify` takes no 403 for a rate limit now.
  `Gcloud_runtime.classify` keeps only its own rule: a 403 whose older
  `errors` item has reason `rateLimitExceeded`, `userRateLimitExceeded` or
  `apiLimitExceeded` is classified as a 429. `test_runtime`'s 15 cases
  and `test/io`'s retries unchanged.

Per-call settings, exposed in the three runners:

- `run ?headers ?on_response` (passed to the runner's `Client.run`). Not
  added to `Gcloud_runtime.RUNNER.run` (every implementation would
  break: the service layers' fakes, the BigQuery agent's layer): elsewhere
  an operation takes headers with `Openapi_runtime.add_headers`.
- `Client.make`, `of_credentials`, `default ?cache`. Safe with bearer
  tokens: the key is `meth ^ url ^ MD5(all request headers)`
  (`Cache.key`), the `Authorization` header included, so an entry serves
  only the same token (a renewed token starts afresh) and never other
  credentials; an API key is in the URL, so in the keys, in clear
  (documented). Media `exchange` makes its runner without a cache.
  `test/io` "per-call headers, responses, a cache": a header sent, the
  statuses 200 then 304 seen by `on_response`, the stored response
  decoded, another token sends no `If-None-Match`. Not checked live.

## Path encoding: Logging's log names

Logging log names carry a percent-encoded id (`projects/p/logs/a%2Fb` for
`a/b`, "must be URL-encoded" in Discovery). `path_reserved` sends
`a%252Fb`. Live (`checks/live_api`, "log names", Lwt and Eio): an entry
written to `PREFIX-la%2Fsub` and one to `PREFIX-lb%2Fsub`, both listed
by `logs.list` under those names; `logs.delete` at `.../logs/PREFIX-la%252Fsub`
(the generated operation) and at `.../logs/PREFIX-lb%2Fsub` both succeed
(an empty answer, no error), and neither log is listed 10 s later. The
server decodes the path once and finds the name as documented; `%2F`
works too. Google's clients, read 2026-12-03: google-api-go-client's
`logging/v2/logging-gen.go` (`ProjectsLogsDeleteCall.doRequest`:
`ResolveRelative(c.s.BasePath, "v2/{+logName}")`, then `googleapi.Expand`)
sends the name with `%` encoded: `googleapi.go` `Expand` sets `u.RawPath`
to `uritemplates.Expand`'s escaped form, whose reserved set
(`[^A-Za-z0-9\-._~:/?#[\]@!$&'()*+,;=]`, `pairWriter.Escape`) encodes `%`,
so `a%252Fb`; cloud.google.com/go/logging (gRPC, no path) builds the name
with `internal.LogPath`, the id's `/` as `%2F`. So
raw-name semantics stay everywhere, the Logging layer's `delete_log` uses
the generated operation (its path override removed), and upstream's
`path_reserved` needs no variant. Other documents whose path parameters
are said to be URL-encoded (`urlencoded_params.py` in the scratch
scripts): Artifact Registry tags (1 per version), IAM v2 policies'
attachment points (5), Merchant API product ids (10), Logging (5): not
checked live (APIs not enabled); Go sends them the same way.

## Regional endpoints

152 of the 523 documents (78 APIs) list `endpoints`: 4,924 "Regional
Endpoint"s (`S.L.rep.googleapis.com`, 270 of them `batch-S.L.rep...` for
Datastore and Firestore, 4 `S-preprod.L.rep...` for Vertex AI) and 282
"Locational Endpoint"s (`L-S.googleapis.com`: Run, Composer, Vertex AI).
A location can have several (Run: one of each kind; Datastore: two
regional). Locations include multi-regions (`us`, `eu`) and `in`.

Design (`a60b924`):

- `Gcloud_runtime.Endpoint`: `kind` (`Regional`, `Locational`, from the
  description), `t`, `api` (root URL, mTLS root, endpoints, `by_name`),
  `url ?kind api l` (of several, the service's own host), `locations`,
  `at ?kind l op` (per call; `Invalid_argument` for a location the API
  lacks or an operation not on a registered root), `resolve ?location op`
  (what the runners do), `in_universe`, `universe`.
- Each generated library has `api_endpoints.ml` (its `Endpoint.api`,
  which registers it by root URL) and its main module `endpoints`,
  `endpoint ?kind l`, `locations`. Each resource module refers to
  `Api_endpoints.api`, so that the registration happens before any of its
  operations exists (the main module may not be linked: its resources are
  aliases). Versions of one API share a root URL: merged.
- Runners: `Client.make`, `of_credentials`, `default ?location`; `make
  ?universe_domain` (else `GOOGLE_CLOUD_UNIVERSE_DOMAIN`, else
  `googleapis.com`; for credentials, theirs). Every operation (`run`,
  pages, operations' polls, media requests and the start of a resumable
  session; not session URIs, which are not root URLs) goes through
  `Endpoint.resolve` then `Endpoint.universe`, unless the client has a
  `base_url` (an emulator), which replaces everything.
- `resolve`: for an API `by_name` (`Profile_google.regional_names`:
  Secret Manager only), the regional endpoint of the location in the
  request's path (`.../locations/L/...`, not `global`), whatever the
  client's location, else the root URL; for other APIs, with the client's
  `location`, the API's regional endpoint there, `Invalid_argument`
  (before any request) if it lists none: no silent fallback to the global
  endpoint, which would defeat residency. Use a client without location
  for those APIs (IAM, Resource Manager, ...). Token requests do not go
  through it.
- Universe: hosts ending in `.googleapis.com` take the client's universe
  instead (`S.L.rep.U` too). Offline only (`gen/test`). mTLS roots are
  listed (`mtls_root_url`), not used: not done.

Automatic selection by name is per API, because the documents cannot tell:
no description says that located names need the regional endpoint, and
the live answers differ by API. Live (`checks/live_api`, "endpoints",
Lwt and Eio, `europe-west1`):

| Request | Answer |
|---|---|
| Secret Manager, regional secret, created and read by a plain client | ok (sent to `secretmanager.europe-west1.rep.googleapis.com` by name) |
| the same, forced to the global endpoint | 400 `INVALID_ARGUMENT` "does not match the expected format [projects/*/secrets/*]" |
| a global secret, get and list on the regional endpoint (`at`) | 400 `INVALID_ARGUMENT` "... [projects/*/locations/*/secrets/*]" |
| regional secret, client in europe-west1 | ok |
| Pub/Sub publish, client in europe-west1, topic with storage policy `[europe-west1]`, `enforceInTransit` | ok |
| the same, topic without policy | 400 `FAILED_PRECONDITION` "received at a regional Pub/Sub endpoint ... enable `enforce_in_transit`" |
| Pub/Sub publish at `europe-west1-pubsub.googleapis.com` (locational, not in the document), no policy | ok |
| Pub/Sub topics list, client in europe-west1 | ok (global names) |
| Run services list in europe-west1: global, regional, locational | ok, ok, ok |
| Resource Manager, client in europe-west1 | `Invalid_argument` (no endpoint), no request |
| Storage, a US bucket's metadata, client in europe-west1 | 404 "Request specified endpoint location europe-west1, but bucket ... was created in a different location" |

Media with a located client (`GCLOUD_CHECK_LOCATION=europe-west1
checks/media/live_{lwt,eio}.exe`: the bucket in `EUROPE-WEST1`, the client
made with `~location`): all checks passed with both runners (simple,
multipart, resumable in 9 chunks, a session interrupted and resumed from
its URI, a session cancelled, downloads whole, by range, interrupted and
resumed, gzip); every request went to
`storage.europe-west1.rep.googleapis.com` (and the token endpoint):
session URIs come back on the regional host.

So Secret Manager is regional-only both ways (by name, automatic); Run
accepts located names everywhere (not `by_name`); Storage's regional
endpoints serve only buckets of that location. **Pub/Sub**: its document
lists regional endpoints (`pubsub.L.rep.googleapis.com`), not the
locational ones (`L-pubsub.googleapis.com`). Google's "Pub/Sub service
APIs overview" (read 2026-12-03): the global endpoint routes to a nearby
region; a locational endpoint routes to its region ("almost always"), may
route a publish elsewhere for the storage policy, and gives no strong
residency; a regional endpoint never re-routes, and needs the topic's
storage policy to include its region with `enforce_in_transit`. Pub/Sub
names carry no location, so nothing is automatic: a client with
`~location` (regional, as the document lists), or `Endpoint.at` per call;
a locational endpoint is not listed, so only by setting the operation's
`base_url` (`{ op with base_url = Some "https://europe-west1-pubsub.googleapis.com/" }`,
checked live). Operations' polls follow the client's location, and for
Secret Manager their names; a per-call `at` does not reach the polls.

Secret Manager layer: `regional` and `endpoint` removed (the runners do
it); its live check's generated `get` of a regional secret now succeeds
(it was the global endpoint's 400).

## PATCH bodies with null

Upstream's mechanism (`Normalise.mark_sent`): a member of a type reachable
from a request body is `'a option option` if it is optional, `nullable`,
not read-only and without `x-zero-default`. It does not apply here:
Discovery has no `nullable`, and `main.ml` gives `Shared.plan` no sent
roots. Making it apply would change shared records (Storage's `Bucket` is
the response of `get` and the body of `patch`) for every reader, and it
cannot say "remove this map entry" anyway.

Chosen (`d777134`): `Gcloud_runtime.with_nulls : string list list -> 'a op
-> 'a op`, an operation transformer: the typed body is encoded, each path
(JSON member names, a map key being a name: `[ ["labels"; "env"];
["defaultEventBasedHold"] ]`) set to `null`, objects on the way created or
kept. Refused (`Invalid_argument`): no body or not JSON, an empty path, a
path the body sets to a value (a conflict), a path through a non-object.
Additive (no generated signature changes), works for every API; paths are
lists so that keys with dots (object metadata) work. The REST-first APIs'
`patch` methods say so in their docs (64 methods in `api/`: Storage,
Compute, BigQuery).

Rejected: `string option String_map.t` maps in request types (changes the
shared records for readers, covers maps only); a per-method `?clear`
argument (a generator change on every patch method of three APIs, still
strings, no more checking than a function); a generated `patch_json`
(untyped bodies).

Tests: `gen/test` (a key removed beside one set, a key with a dot, a
scalar, the whole map, the refusals). Live: `checks/live_api` (generated
API): a bucket patched with a label, `defaultEventBasedHold: true` and a
lifecycle rule, then `with_nulls [labels.phase; defaultEventBasedHold;
lifecycle]` with a label set: the label removed, the other set, the
lifecycle cleared; **`defaultEventBasedHold: null` is ignored** (stays
true; cleared with `false`, checked). Storage layer: `Buckets.update` and
`Objects.update` build the generated records and `with_nulls`; its live
check now sets `cacheControl` first and clears it with `""` (null).

## Client.project

`Client.project` (Lwt and Async: `string option` in the I/O; Eio:
direct) and `?project` on `Client.make`, `of_credentials`, `default`.
Order: the client's `project`; for credentials, their project id
(`Auth.project_id`: `GOOGLE_CLOUD_PROJECT` or `GCLOUD_PROJECT`, a
service-account key's `project_id`, gcloud's configuration for the
well-known file, the metadata server), else their quota project; for
`make`'s static credentials, `GOOGLE_CLOUD_PROJECT` or `GCLOUD_PROJECT`
(`Gcloud_auth.env_project`, new), else its `quota_project`. The quota
project stays last, as the five layers did. The layers' runner members
(`default_project` for Storage, Pub/Sub, Secret Manager; `project_id` for
BigQuery and Logging) are now `Client.project`. `test/io`: the order,
without credentials.

## Small items

- **`{!Gcloud_runtime.Error}`**: not resolved. Tried: the exception in a
  module of its own re-exported inside the include
  (`include module type of struct include Openapi_runtime exception Error
  = Errors.Error end`), and an intermediate module `Base` (`include
  Openapi_runtime exception Error = ...`) included with `module type of`.
  The compiler's printed signature has one `Error`, but odoc (3.2.1) still
  sees both in the include's expansion ("ambiguous: exception-Error,
  exception-Error"): odoc's shadowing covers types, values, modules and
  classes, not exceptions. Removing upstream's from the signature would
  mean writing `Openapi_runtime`'s signature out. Docs keep code spans
  (or `exception-Error`, which odoc accepts but may link to the first).
  For upstream (below).
- **Plain string members** (`signedBlob`): `lenient` turns `null` into
  `""`, and absence too (`~dec_absent`); a malformed base64 value is a
  decoding error, not `""` (`Openapi_runtime.base64` raises on a bad
  character; the Storage note said "malformed": it is absent or null).
  Generated docs of plain string and bytes members now say so (607
  members in `api/`; not the 64-bit integers, strings in JSON whose zero
  is `0L`: a first version noted them too, fixed before the check).
- **`uint32` parameters**: `int` (`?max_results:int`), checked when the
  request is made (`Gcloud_runtime.uint32_int_to_string`:
  `Invalid_argument` outside [0, 2^32-1]); members stay
  `Gcloud_runtime.Uint32.t` (they are decoded, where a check fails a
  response, and values beyond 2^30 occur in Compute: ASNs). Trade-off: a
  negative or too large literal fails at run time rather than not
  compiling; on js_of_ocaml (32-bit ints) and wasm_of_ocaml (31-bit)
  values above 2^31-1 or 2^30-1 cannot be given (no Google uint32
  parameter needs them: `maxResults`, BigQuery's `timeoutMs`). 215
  parameters change in `api/` (Compute 203 `?max_results`, Storage 3,
  BigQuery 9 incl. `?timeout_ms`); 2,033 in 28 of the 523 documents.

## Upstream (openapi-gen)

1. `{!Gcloud_runtime.Error}` (as `port.md` problem 4): a front end's
   runtime includes `Openapi_runtime` and has its own `exception Error`;
   odoc (3.2.1) keeps both in the include's expansion even when the
   compiler's signature drops the shadowed one (shadowing in odoc covers
   types, values, modules, classes; not exceptions). Wanted: the runners'
   part (`error`, `exception Error`, `Retry`, `Log`, `Config`, `API`) in
   a module of its own, or odoc's shadowing for exceptions.
2. `Retry.forbidden_rate_limits` (`e185029`, after the pin) replaces
   `github_classify`: gcloud uses neither; staying on `f7cace6`.
3. A profile hook for parameter-only formats would replace the front
   end's renaming of `uint32` to `uint32-parameter` (`Discovery.parameter`).
4. `Cache.key` digests headers with MD5 (`Digest`): fine against
   accidents; say in the docs that it is not meant against chosen
   collisions (a shared store across users).

## Checks (2026-12-03, final code)

- `dune build`, `dune test --force` (Lwt, Eio, Async suites, the five
  service layers' tests), `dune build @doc` (0 warnings), `gen/gen-api.sh`
  twice: identical (md5 of every file), `git status api` clean.
- All documents (`gcloud-scratch/gen2/scripts/genall_par.sh`, a copy of
  `port/scripts/genall_par.sh` pointed at this tree; generator of
  `3323230`, annotations `presence/ann311`): 523 of 523 generated (31,176
  methods, 0 skipped, 71 uploads, 36 downloads), 322 of 322 compiled (the
  311 preferred and the 11 others with media methods), 0 failed; 13 min
  wall. Build tree deleted.
- Live, both runners unless said: `checks/live`, `checks/auth/live_{lwt,eio}`
  (impersonation and key sections skipped: not set), `checks/live_api`
  (0 failures; names, log names, endpoints, merge patches as above),
  `checks/media` (all passed; again with `GCLOUD_CHECK_LOCATION=europe-west1`),
  `checks/js/smoke` and `gzip` (node), `checks/services/storage` (Lwt, Eio,
  Async, js, signing vectors), `secretmanager`, `bigquery`, `logging`,
  `pubsub` (0 failures each). Not run: the Async runner against
  endpoints and `~location` (same code as Lwt's), universe rewriting
  (offline only), the cache against Google (offline only).
- Left in the project afterwards: no `gcloud-ocaml-check-` topic,
  subscription, snapshot, secret (global, europe-west1), bucket (live or
  soft-deleted), Run service (europe-west1) or log, no
  `gcloud_ocaml_check_` dataset (`gen2/scripts/leftovers.sh`).

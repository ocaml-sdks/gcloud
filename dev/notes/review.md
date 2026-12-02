# The two reviews, fixed (2026-12-02)

Two independent reviews of the pre-port tree (`a6c0dd2`):
`gcloud-scratch/review-auth/findings.md` (authentication and runtime
core, with experiments e1 to e9) and `gcloud-scratch/review-gen/findings.md`
(media and generator front end). Fixed on `openapi-gen-port` from
`8ccffee`, one commit per finding or small group, each with a test that
failed first (but where said). Deferred: what needs upstream's newer
`main` (review-gen 2 in part, 8 in part, 9), for the rebase on it; the
vendored branch is not touched.

## Authentication and runtime core (review-auth)

| # | Finding | Status | Test |
|---|---|---|---|
| 1 | An `external_account` file's URLs used as given (a local file's contents POSTed to the file's host) | fixed, `a9c69ec`: checked by default, `~trust_urls:true` to skip | `test/auth` "untrusted files": the stealing file refused with 0 requests (sent with `~trust_urls`), 34 URLs and files loaded |
| 2 | Eio: a failing refresh re-run by each queued caller | fixed, `5f8e506` (callers waiting during a refresh take its result: a generation counter) | `test/auth` concurrency: 20 callers, the refresh failing, 1 token request (Eio was 20) |
| 3 | Async `items`: a failing page blocks the reader | fixed, `382063e` (a pipe of results) | `test/io/test_io_async`: a 403 page, `Ok t1` then `Error` |
| 4 | A selfLink without `://` changed the host | fixed, `24e5d72` (`parse_url`: an absolute URL's path, or an absolute path; anything else `Invalid_argument`) | `test/test_runtime` "Compute-style operations" |
| 5 | Token URLs lost a final `/` | fixed, `24e5d72` (origin and target sent apart) | `test/auth` "URLs ending in /" |
| 6 | Invalidated during a failing refresh, the token handed back | fixed, `5f8e506` | `test/auth` "token cache" |
| 7 | Expired-on-arrival tokens refreshed on every call; `nan`, `inf`, `1e400`, `0x10`, `-5` taken as `expires_in` | fixed, `5f8e506` (both errors) | `test/auth` "odd expires_in", "expired on arrival" |
| 8 | Blocking polls ignore the wait's deadline | fixed, `f254695` (a last poll cut at the deadline, one attempt; the cancel one attempt of 10 s; the runners' `run ?retry`) | `test/io` "operations, deadlines" (and `waited`) |
| 9 | Page cycles A, B, A loop | fixed, `0cf6b6c` (`Page.follow`, the tokens sent) | `test/io` "a cycle of tokens" (query, body, iterators) |
| 10 | A real token sent to an emulator's `http://` base URL | fixed, `99ca058` (refused to a non-loopback host unless `~allow_http:true`; API keys too) | `test/io` "credentials over plain http" (written with the fix: the runners had no check to fail) |
| 11 | API design | Cloudflare types: fixed by the port (`Openapi_runtime`'s, `GCLOUD_LOG`); Async client aligned, `382063e`; `Page_cycle` error, `0cf6b6c` | `test/io`, `test/auth` with Async |
| 12 | Nits | fixed, `c30138e` (project id asked again while not found; the IAM source token renewed after a 401; `[x]` headers only; no-op let, redundant match) | `test/auth` (project id after a 404, source token refused), `test_auth` (a line that is not a header) |

Missing tests, now there: concurrent callers when the refresh fails;
Eio cancellation mid-refresh (passed before the fix: Eio's `catch` lets
`Cancelled` through, so a cancelled refresh does not complete); Async at
run time (`test_io_async`, `test_auth_async`, `test_media_async`: paging,
the token cache, a media download; same output as Lwt); invalidation
during a refresh; odd `expires_in`; blocking wait with a deadline;
`Retry-After` as an HTTP date; page cycles; a 401 on a `POST` (sent again
with its body); tokens in no log event or error message (an API key is in
logged URLs, as documented: pending upstream's `Log.redact`); URLs ending
in `/`; `Operation_timeout`'s `waited`. Found by the new tests: closing
Async `items`' pipe early made the next page raise "write to closed pipe"
to the monitor (fixed in `382063e`).

Item 1 details. The host patterns are google-auth-library-python's
(v2.7.0 to v2.16.0; `google/auth/external_account.py` at `7ca711f`,
lines 439-445 `_TOKEN_URL_PATTERNS`, also for `token_info_url`, and
454-460 `_SERVICE_ACCOUNT_IMPERSONATION_URL_PATTERNS`; removed in v2.16.1,
`8b95515`, "for TPC support", as in Node `a278d19`, Java `35495b1` (which
keeps an https check) and Go `c82d0e1`), with the file's universe domain
for `googleapis.com`: `sts.U`, `L.sts.U`, `sts.L.U`, `L-sts.U`,
`sts-L.p.U` (`.mtls` allowed before `.U` for STS), the same with
`iamcredentials`. The universe domain is the file's own: a file naming
`"universe_domain":"evil.example"` and `https://sts.evil.example/...`
passes (tested): the check stops a file pointing a Google universe's
credentials elsewhere, not a hostile file. The alternative: accept by
default only the universe the caller expects (`googleapis.com` unless
given), which is what the decision did not say. `credential_source.url`
must be https; AWS sources (not
implemented) are not checked. Sources and verbatim patterns:
`gcloud-scratch/fix/research/sts-iam-url-allowlists.md`. Consequences to
know: Azure's subject token URL (`http://169.254.169.254/...`, what
`gcloud iam workload-identity-pools create-cred-config --azure` writes)
is refused by default, as the decision asks (https); regional STS
endpoints with more labels (`sts.us-east1.rep.googleapis.com`) are not
in the 2023 patterns and are refused.

Signatures changed: `Gcloud_runtime`: `error` has `Page_cycle of { token
}`; new `url`, `parse_url`, `url_origin`, `is_loopback`,
`plain_http_host`, `check_plain_http`, `Page.sent`, `Page.none_sent`,
`Page.follow`; `RUNNER.run ?retry`. `Gcloud_auth`: `check_urls`;
`File.external_account` and `File.external_authorized_user` have
`token_info_url`; `?trust_urls` on `external_account`,
`external_authorized_user`, `of_file`, `default`. Runners: `run ?retry`;
`Client.make`, `of_credentials`, `default ?allow_http`, `default
?trust_urls`. `Gcloud_async`: `Client.make ?quota_project`,
`Client.default`, `Client.credentials`; `items` and `Media.download`
give `(_, exn) result` pipes.

## Media and generator front end (review-gen)

| # | Finding | Status | Test |
|---|---|---|---|
| 1 | fetch + a gzip object served as stored: the download stopped at the compressed size | fixed, `03c9cac` (no size from `Content-Length` when encoded); live check `6e1885c` | `test/media` (an in-memory runner giving a decoded body); `checks/js/gzip.bc.js` under node: before, 52,475 of 740,000 bytes; after, all checks passed |
| 2 | A transcoded download cut without its last chunk taken as complete (cohttp, Eio) | deferred to the rebase (upstream's transport); the gcloud part done in `03c9cac`: `Fake_gcs` combines an encoding fault and a body fault | `test/media` "transcoded and cut": curl detects it and resumes; cohttp and Eio record 50,000 bytes (pending) |
| 3 | Resumable `send` of a string quadratic | fixed, `03c9cac` (slices; pending bytes compacted once half is behind) | `test/media`: 16 MiB in 256 KiB chunks, allocation under 8 times the data |
| 4 | One enum module per method for shared parameters | fixed, `6bfcb9d`; names in the order of their bases | `gen/test` (the modules of `projects_items.mli`) |
| 5 | Async streaming download failures invisible | fixed, `5e49008` (a pipe of results) | `test/media/test_media_async` (the corrupt download's error) |
| 6 | A 206 shorter than the range accepted | fixed, `03c9cac` (the rest asked for) | `test/media` "a 206 shorter" |
| 7 | CR/LF in a multipart content type | fixed, `03c9cac` | `test/media` "header values" |
| 8 | Session URIs in logs and in an `Invalid_argument` | logs: deferred to the rebase (`Log.redact`); the message: fixed, `03c9cac` | `test/media` "a relative session URI" |
| 9 | `uint32` as `int` | deferred to the rebase (`Uint32.t`) | - |
| 10 | Operation results typed from another API | fixed, `fd4a5d6`: untyped unless `Empty` or checked live | `test/io` (rename untyped); `checks/live_api` |
| 11 | API design | docs runner-neutral and `aggregatedList` paginated, `bb5d740`; `?projection` kept on `*_media`; unit names: see below | `gen/test` (an aggregated page and its next) |
| 12 | CRC skipped for gzip served as stored by non-decoding backends | fixed, `03c9cac` (checked when the bytes received are as many as `x-goog-stored-content-length`) | `test/media` "gzip served as stored": another hash is a mismatch |
| 13 | Annotation tools fail quietly | fixed, `fd4a5d6` | the tools on fixtures (below) |

Item 4: over the 523 documents, 1,286 parameter enum modules before and
958 after (331 removed in 103 documents, 3 added: contactcenterinsights
v1's `View2` for `Get_view` and `List_view`, in 3 resources, where a
schema has `View`); a parameter of one method keeps its method prefix
when a schema has its name. Committed APIs: 26 modules removed in 5
versions, none renamed (the methods use the existing shared module):
Storage `buckets` (`Insert_`, `List_`, `Patch_`, `Restore_`,
`Update_projection`, `Patch_` and `Update_predefined_acl`, `Patch_` and
`Update_predefined_default_object_acl`), `objects` (`Get_`, `Insert_`,
`List_`, `Move_`, `Patch_`, `Restore_`, `Rewrite_`, `Update_projection`,
`Copy_` and `Rewrite_destination_predefined_acl`, `Patch_` and
`Update_predefined_acl`), BigQuery `datasets` (`Update_update_mode`),
Compute `subnetworks` (`Get_views`, `List_views`), Pub/Sub
`projects.schemas` (`List_view`, `List_revisions_view`). Lists:
`gcloud-scratch/fix/{before,after}.modules`, `before.api.modules`,
`after.api.modules`.

Item 10, per method: `storage.folders.rename`: untyped (checked live,
`phase3.md`: a `google.storage.control.v2.Folder` whose `name` is the
full resource name, not the JSON API's `Folder`); `folders.deleteRecursive`:
`unit` kept (`Empty`, checked live); `anywhereCaches.insert`, `update`,
`rapidCaches.insert`, `update`, `disable`: untyped (not checked). The
rule (an RPC of another version than the document's) also untypes IAM
v1's `workloadIdentityPools.create`, `delete`, `patch`, `undelete`
(matched in `google.iam.v1beta`, not checked).

Item 11: generated docs name a runner's function and the three runners.
Compute's `aggregatedList` (items a map of scoped lists): a `Page.t` of
the map's bindings, `(scope, scoped list)`: Compute 146 to 199 of 203
paginated methods resolved. `?projection` and the like stay on the
download variants: no Discovery marker says a parameter only shapes the
metadata (a rule by name would be a guess; Storage ignores it with
`alt=media`). Unit names in signatures (`Schemas_<resource>`,
`Schemas_<digest>`) are the port's (stable while a unit's schemas are);
the main module's aliases (`Gcloud_storage_v1.Object`) are the names to
use: not changed.

Item 13: `presence_annotations.py`: a missing document of LIST or a protoc
failure fails the run (exit 4, the other versions written); a file that
is not JSON is reported; presence of proto2 and editions fields (none in
googleapis at `fc38bc19`: checked by a grep of a clone); proto3 unchanged
(the 311 rerun gives the same files, and the 12). `lro_annotations.py`: a
guard keeps a method's old result type unless `--accept` (exit 3); every
document is checked before any file is written (exit 4). Both write
atomically (`annotations_file.save`). Tested in
fixtures (a broken proto, a proto2 file, a missing document; deleted
since, with grpcio-tools and the googleapis clone) and on the committed
annotations; not in `dune test` (the tools need googleapis and
grpcio-tools).

Found while checking the fixes, fixed: a range ending past the data's
end failed with a 416 after `03c9cac` (it gave the bytes there were);
a gzip object served as stored and cut short was taken for complete with
cohttp and Eio once `Content-Length` no longer bounded encoded bodies
(it does again on native backends, which do not decode: `dc20695`);
Async `items` fetched a page after the reader closed the pipe (`cdeefc9`).
Item 11's map rule picks, over the 523 documents, only `items` of
`aggregatedList` (493 methods, all Compute versions).

Generated API changes (12 committed versions): the 26 enum modules above;
Compute's 53 `aggregated_list` return `(R.t, string * Scoped.t) Page.t`
(were `R.t`); Storage `anywhere_caches.insert`, `update`,
`rapid_caches.insert`, `update`, `disable`, `folders.rename` and IAM's
4 above return `Jsont.json Operation.t`; docs.

## Checks (2026-12-02)

`dune build`, `dune test --force` (Lwt, Eio and Async suites), `dune build
@doc` (0 warnings), `gen/gen-api.sh` twice (identical, and as
committed). All documents with the generator of `bb5d740`
(`port/scripts/genall_par.sh`, annotations `presence/ann311`): 523 of 523
generated, the 322 (311 preferred, 11 others with media methods)
compiled, 0 failed (38 min wall, load from other sessions; the runtime
copied at `6e1885c`: later commits change no signature it uses). Live,
project of the brief: `checks/live`, `checks/auth/live_{lwt,eio}`
(impersonation and key sections skipped: not set), `checks/live_api` (0
failures, leftovers 0), `checks/media` (all checks passed, run again
after `dc20695`), `checks/js/smoke`, `checks/js/gzip` (all checks
passed; before `03c9cac`, 52,475 of 740,000 bytes). No
`gcloud-ocaml-check-` topic, subscription, secret, bucket (live or
soft-deleted) or Run service (europe-west1) left.

## Changes needed upstream (openapi-gen), for the rebase

- A chunked body without its terminating chunk is a transport error in
  the cohttp-lwt and Eio backends (review-gen 2; curl and Async report
  it).
- `Log.redact` (upstream `main`): session URIs (`upload_id`) and API keys
  in logged URLs (review-gen 8; `test/io`'s API key lines and the media
  logs will change).
- `Uint32.t` and `Profile.integer` (review-gen 9).
- Wanted, not needed: a download that says whether the backend decoded
  the body (fetch), which would replace the length test of review-gen 12.

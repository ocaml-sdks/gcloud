# The two reviews, fixed (2026-12-02)

Two independent reviews of the pre-port tree (`a6c0dd2`):
`gcloud-scratch/review-auth/findings.md` (authentication and runtime
core, with experiments e1 to e9) and `gcloud-scratch/review-gen/findings.md`
(media and generator front end). Fixed on `openapi-gen-port` from
`8ccffee`, one commit per finding or small group, each with a test that
failed first (but where said). Deferred then, done since on upstream's
`main` (review-gen 2, 8, 9; below, "On openapi-gen's main"), with two
hardening points of review-auth 1, Google's 403s and reserved
expansion.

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
logged URLs, as documented: redacted since `59e5222`); URLs ending
in `/`; `Operation_timeout`'s `waited`. Found by the new tests: closing
Async `items`' pipe early made the next page raise "write to closed pipe"
to the monitor (fixed in `382063e`).

Item 1 details (as fixed in `a9c69ec`; hardened since, see "On
openapi-gen's main"). The host patterns are google-auth-library-python's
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
| 2 | A transcoded download cut without its last chunk taken as complete (cohttp, Eio) | fixed: `Fake_gcs` combines an encoding fault and a body fault (`03c9cac`); upstream's cohttp and Eio backends read bodies themselves and fail a cut one (`27422d6`, pinned in `75343c2`); test made real in `59e5222` | `test/media` "transcoded and cut": all four backends resume (a `Range` request from byte 50,000, 307,200 bytes equal; was 50,000 bytes, DIFFERENT with cohttp and Eio), and without retries fail with a transport error (new) |
| 3 | Resumable `send` of a string quadratic | fixed, `03c9cac` (slices; pending bytes compacted once half is behind) | `test/media`: 16 MiB in 256 KiB chunks, allocation under 8 times the data |
| 4 | One enum module per method for shared parameters | fixed, `6bfcb9d`; names in the order of their bases | `gen/test` (the modules of `projects_items.mli`) |
| 5 | Async streaming download failures invisible | fixed, `5e49008` (a pipe of results) | `test/media/test_media_async` (the corrupt download's error) |
| 6 | A 206 shorter than the range accepted | fixed, `03c9cac` (the rest asked for) | `test/media` "a 206 shorter" |
| 7 | CR/LF in a multipart content type | fixed, `03c9cac` | `test/media` "header values" |
| 8 | Session URIs in logs and in an `Invalid_argument` | the message: fixed, `03c9cac`; logs: fixed, `59e5222` (`Api.log_redact` = `Gcloud_runtime.log_redact`: upstream's `Log.default_redact` and Discovery's `oauth_token`; URLs redacted in `pp_auth_error`, `check_urls`' messages and the
other `Invalid_credentials` naming a URL, `5a4d51c` and after) | `test/media` "session URIs in logs": the session id in 0 of 4 events, `upload_id=REDACTED` in 2 (was the id in 2; the pending test looked for `upload_id=`, which redaction keeps); "a relative session URI"; `test/io`: the API key in no log event (was in all); `test_runtime`: `redact_url`, `pp_auth_error`; `test/auth`: a subject token URL's key redacted in an error |
| 9 | `uint32` as `int` | fixed, `f8183e7`: `Gcloud_runtime.Uint32.t` (openapi-runtime's, range-checked) through `Profile_google.formats` | `gen/test`: a member at 2^32-1 and 3,000,000,000, a list, a plain (`x-zero-default`) member, out of range, negative and malformed values refused, a query parameter at 2^32-1 |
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

## On openapi-gen's main (2026-12-02)

`vendor/openapi-gen` is upstream `main` at `92e35c2` (pushed, CI green),
first `0630c70`; no fork any more (`dev/notes/port.md`). Commits
`75343c2` to `842348e`.

**review-gen 2, 8, 9**: table above. uint32 in the 12 committed versions
(`f8183e7`): 269 types change, in 3 versions. 215 query parameters
become `?..:Gcloud_runtime.Uint32.t`: `?max_results` of every Compute
`list`, `aggregated_list` and the like (203), Storage `buckets.list`,
`objects.list`, `projects.hmacKeys.list`, BigQuery `datasets`, `jobs`,
`models`, `projects`, `routines`, `tabledata`, `tables` `list` and
`jobs.getQueryResults` (with its `?timeout_ms`). 54 members: BigQuery
`QueryRequest.{maxResults,timeoutMs}`,
`TableDataInsertAllResponse.insertErrors[].index`; Compute
`BfdPacket.{length,minEchoRxIntervalMs,minRxIntervalMs,minTxIntervalMs,multiplier,myDiscriminator,version,yourDiscriminator}`,
`BfdStatus.negotiatedLocalControlTxIntervalMs`,
`BfdStatusPacketCounts.{numRx,numRxRejected,numRxSuccessful,numTx}`,
`BgpRoute.med`, `BgpRouteAsPath.asns32`,
`BgpRouteNetworkLayerReachabilityInformation.pathId`,
`ExchangedPeeringRoute.priority`, `ExternalVpnGatewayInterface.id`,
`HealthAggregationPolicy.{healthyPercentThreshold,minHealthyThreshold}`,
`HttpFaultAbort.httpStatus`, `HttpRetryPolicy.numRetries`,
`InterconnectApplicationAwareInterconnectBandwidthPercentage.percentage`,
`InterconnectAttachmentConfigurationConstraintsBgpPeerASNRange.{max,min}`,
`InterconnectAttachmentL2ForwardingGeneveHeader.vni`,
`InterconnectAttachmentPrivateInfo.tag8021q`,
`NotificationEndpointGrpcSettings.retryDurationSec`,
`PacketMirroring.priority`,
`Route.{nextHopInterRegionCost,nextHopMed,priority}`,
`RouteAsPath.asLists`, `RouterBgp.{asn,keepaliveInterval}`,
`RouterBgpPeer.{advertisedRoutePriority,peerAsn}`,
`RouterBgpPeerBfd.{minReceiveInterval,minTransmitInterval,multiplier}`,
`RouterNatRule.ruleNumber`, `RouterStatusBgpPeerStatus.numLearnedRoutes`,
`SecurityPolicyRuleNetworkMatcher.srcAsns`,
`ServiceAttachment.{natIpsPerEndpoint,propagatedConnectionLimit}`,
`ServiceAttachmentConnectedEndpoint.propagatedConnectionCount`,
`ServiceAttachmentConsumerProjectLimit.connectionLimit`,
`VpnGatewayStatusTunnel.{localGatewayInterface,peerGatewayInterface}`,
`VpnGatewayVpnGatewayInterface.id`, `WeightedBackendService.weight`;
Storage none. In each `make` too. Literals: `Gcloud_runtime.Uint32.of_int_exn
3`. List: `gcloud-scratch/main/uint32/api-uint32-changes.txt`. Over the
523 documents, 592 members are `Uint32.t` (142 in the 322 compiled).

**Credential files** (review-auth 1, `5a4d51c`):

- Universe: a file's `universe_domain` (absent: `googleapis.com`; an
  impersonation's, its source's) must be the caller's: `~universe_domain`
  (`of_file`, `default`, `external_account`, `external_authorized_user`,
  the runners' `Client.default`), else `GOOGLE_CLOUD_UNIVERSE_DOMAIN`
  (`of_file`, `default`), else `googleapis.com`; case aside; checked
  whatever `~trust_urls` (`Gcloud_auth.check_universe`), for every file
  type: a `service_account`'s universe decides the IAM Credentials host
  its JWT goes to when it is an impersonation's source, and the API
  hosts its self-signed JWTs are for. Refused: `"<type>: universe_domain
  evil.example, not the expected googleapis.com (to accept it:
  ~universe_domain:"evil.example", or
  GOOGLE_CLOUD_UNIVERSE_DOMAIN=evil.example)"`. The variable's semantics:
  google-api-core `universe.py` (google-cloud-python `16a402dc`, lines
  44-45, 127-144, 238-244): the client's universe, option then variable
  then `googleapis.com`, compared with the credentials' (mismatch:
  `UniverseMismatchError`); the same in google-api-go-client
  `internal/settings.go` 246-260 (`cfd6a94c`), cloud.google.com/go/auth
  `httptransport/transport.go` 503-547 (`4aba8d32`), Node's
  `apirequest.ts` 334-375; no auth library reads it (grep: 0 hits in
  google-auth, golang/oauth2, google-auth-library-nodejs and -java).
  `token_uri` of a `service_account` file is not checked: the JWT sent
  there is signed with the file's own key.
- STS and IAM hosts, added to the 2023 patterns: `sts.L.rep.U` and
  `sts.L.rep.mtls.U` (Google's "Best practices for using Workload
  Identity Federation": "replace https://sts.googleapis.com with
  https://sts.REGION.rep.googleapis.com, or if you use mTLS ...
  https://sts.REGION.rep.mtls.googleapis.com"; gcloud 594.0.1
  `command_lib/iam/byoid_utilities/cred_config.py` 39-67,
  `--sts-location`; 43 regions in the VPC "regional service endpoints"
  table), `iamcredentials.mtls.U` (google-auth `google/auth/iam.py`
  39-56; `cred_config.py` 91-103 with mTLS; it matched `svc.L.U`
  already). Not added: regional IAM Credentials hosts (none documented:
  the regional endpoints table has no IAM Credentials row; gcloud writes
  the global one even with `--sts-location`, `cred_config.py` 264-269),
  STS over PSC beyond `sts-L.p.U` (no page names one). No current Google
  library checks these hosts (sources in
  `gcloud-scratch/main/research/notes.txt`); Google's own validation
  table (docs "externally sourced credentials", 2026-12-01) lists only
  the global hosts.
- `credential_source.url`: https anywhere, or http to a metadata server
  only: an IP literal in `169.254.0.0/16` (dotted decimal, no leading
  zeros), `[fd00:ec2::254]`, or loopback (127/8, `[::1]`, `localhost`);
  `~trust_urls:true` for anything else. What gcloud's `--azure` writes
  (`cred_config.py` 558-585: `http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=...`,
  `Metadata: True`) loads; AWS's URLs are of the same host (AWS sources
  are not implemented). Refused: `http://idp.example`, `http://10.0.0.1`,
  `169.254.169.254.evil.example`, `169.254.169.254@evil.example`
  (userinfo), `2852039166`, `169.254.0169.254`, `169.254.256.1`,
  `[fd00:ec2::255]`, `ftp:`.
- Tests: `test/auth` "untrusted files": the cases above.

**403** (`cac014a`): upstream's `Retry.classify` takes a 403 with
`Retry-After`, `x-ratelimit-remaining: 0` or GitHub's abuse message for a
rate limit. `Gcloud_runtime.classify`: a 403 is not retried unless an
item of the older `errors` list has reason `rateLimitExceeded` or
`userRateLimitExceeded` (google-api-python-client `http.py` 80-147,
`d1b5beda`, retries exactly these; Drive's error guide and BigQuery's
error messages say to retry them with backoff) or `apiLimitExceeded`
(BigQuery's: "Retry failed requests with truncated exponential backoff");
then as a 429. Not `quotaExceeded`, `dailyLimitExceeded` (no retry advice;
AIP-194: quota "may not be expected to work for several hours"). Go's
gensupport and storage never retry a 403. `Gcloud_media` follows the
same rule. Tests: `test_runtime` (15 cases), `test/io` (PERMISSION_DENIED
with `Retry-After`, and on an idempotent `POST`: 1 request; a
`rateLimitExceeded` `POST`: 2).

**Reserved expansion** (`842348e`): upstream's `path_reserved` keeps only
`/`. Live (Pub/Sub, `checks/live_api` "names"), topic ID
`PREFIX-r+s~t%41`: sent as upstream writes it (`r%2Bs~t%2541`), the topic
created is `r%2Bs~t%41` (Pub/Sub decodes `%25` but not `%2B` in a
`{+topic}` path); sent as google-api-go-client writes it (`r+s~t%2541`:
its `{+name}` set keeps `:/?#[]@!$&'()*+,;=`, `internal/third_party/uritemplates/uritemplates.go`
20-21, and encodes `%`; Go's net/url then escapes `?` and `#`,
`url.go` 688-734), it is `r+s~t%41`, the ID asked for; sent verbatim
(python's uritemplate 4.2 leaves a value with a valid %XX as is), it is
`r+s~tA`. (With Lwt and curl. With Eio the upstream encoding gave the
right ID: cohttp's `Uri` rewrites the target, `%2B` to `+`, also `%3A`,
`%40`, the other sub-delimiters and `%41`, but not `%25`, `%2F`,
`%5B`, `%5D`: checked with `Uri.of_string`/`path_and_query`, uri of
this switch. The same `op` names another resource with curl than with
Eio.) So keeping only `/` is not safer for Google: it names another
resource. `Gcloud_runtime.path_reserved` shadows upstream's for the
generated code: RFC 3986 pchar (unreserved, sub-delims, `:`, `@`) and `/`
kept, everything else encoded (`%`, `?`, `#`, `[`, `]`). A service
account's `@` is kept, as Google's libraries keep it. Known limit: `[`
and `]` are encoded where Go sends them raw; if a server keeps `%5B`
as it keeps `%2B`, such a name would be another; no Pub/Sub, Storage or
IAM name allows them (not checked elsewhere).

## Problems for upstream (openapi-gen)

1. `path_reserved` encodes sub-delimiters, `:` and `@`: Pub/Sub takes
   `%2B` in a `{+name}` path literally (above; one API, one character,
   with curl; other escapes of reserved characters may be kept as well,
   which is why keeping them literal, as Google's Go client does, is the
   safe side). Proposed: keep RFC
   3986's pchar and `/` (`A-Za-z0-9-._~!$&'()*+,;=:@/`), encode the rest,
   `%` included (Gcloud_runtime.path_reserved, `runtime/gcloud_runtime.ml`);
   its doc's "[?] and [#] would change the URL" stays true. RFC 6570's
   `{+name}` also keeps `?`, `#`, `[`, `]` and `%XX` triplets, which do
   not belong in a path: the doc should say it is not 6570's expansion.
2. `Profile.integer_formats` names `Openapi_runtime.Uint32` whatever the
   profile's `runtime`: a front end whose generated code calls only its
   own runtime module maps `uint32` itself (`Profile_google`). Use
   `runtime ^ ".Uint32"`, or document it.
3. `Uint32` has no `of_int_exn`: literals (`~max_results`) need
   `of_int64_exn 3L`; gcloud adds `Gcloud_runtime.Uint32.of_int_exn`.
4. The integer codecs truncate a JSON number with a fraction
   (`int64_of_number`: `Int64.of_float`): `1.5` reads as `1` for
   `int64`, `int64_string`, `uint64_string`, `Uint32` (read, not run).
5. `Retry.classify`'s 403 rule (any `Retry-After`, `x-ratelimit-remaining:
   0`, an "abuse detection" message) is GitHub's; for an API whose 403 is
   a permission error the front end has to bypass it (gcloud calls it with
   429 for its own rate-limit 403s). A `?forbidden:bool` or the rule in
   `rules` would do.
6. The cohttp backends (Eio, and `openapi-lwt-cohttp`, which also builds
   `Uri.of_string r.url`, `lwt/cohttp/*.ml` 231, 263; not run live)
   send the URL re-serialised by `Uri`: escapes of
   unreserved characters, sub-delimiters, `:` and `@` are decoded on the
   wire, while curl and fetch send the target as built. For Google a
   `%2B` in a `{+name}` path names a resource with curl and another with
   Eio (live, above). The backends should send the target as given (or
   all normalise alike).
7. Log redaction maps URLs only: an `error` inside `Retry` and `Failure`
   events is printed as is (no upstream error carries a URL today:
   checked by grep).

## Checks (2026-12-02, code of 842348e, openapi-gen 92e35c2)

`dune build`; `dune test --force` (Lwt, Eio, Async suites, cohttp media);
`dune build @doc` (0 warnings); `gen/gen-api.sh` twice (identical, and as
committed). All documents (`port/scripts/genall_par.sh` with the
generator of `f8183e7`, annotations `presence/ann311`): 523 of 523
generated, 322 of 322 compiled (6 min wall). Live, project of the
brief: `checks/live` (both runners), `checks/auth/live_{lwt,eio}`
(impersonation and key sections skipped: not set), `checks/live_api`
(both, 0 failures), `checks/media` (both), `checks/js/smoke`,
`checks/js/gzip` (all checks passed). No `gcloud-ocaml-check-` topic,
subscription, secret, bucket (live or soft-deleted) or Run service
(europe-west1) left.

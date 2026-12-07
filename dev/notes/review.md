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

# Review 2, fixed (2026-12-03)

The second review (`gcloud-scratch/review2/findings.md`, of `da0c824`,
with experiments) fixed on branch `split-and-fixes`, from `main` at
`8f7138d`, first moved to openapi-gen `8c9140e` (the runtime split, below),
then to `07887a9` (green on CI, run 47143062920: `ec58257`'s fixes for
findings 1 and 3, `c7d22a4`'s docs, the `ocaml-sdks` URLs; `4bf4c75` and
later, merge-patch constructors upstream, are another task). Each
finding reproduced as a failing test first (output kept in
`gcloud-scratch/fix2/`), then fixed. Every test bounded (a cap on
requests or messages and a deadline in the test itself) and run under a
cgroup memory limit: a first version of the loop test (finding 1) was
not, and grew to 11 GB under Eio (a request's logged text inside the next
request, escaped again at each round).

| # | Finding | Status | Commit | Test |
|---|---|---|---|---|
| 1 | Eio: tokens and bodies in `Logs` at Debug; the reporter over a writer feeds on its own requests | fixed: the writer drops the entries of its own work (`RUNNER.own`/`in_own`: an Eio fibre binding, an Lwt key, an Async execution-context local, around each send) and those written from `on_error` (run under the same mark; a flag only outside the runner's context); `Gcloud_logging_logs.reporter ?filter`, by default no `Info`/`Debug` of the HTTP stacks' sources (`is_transport`); upstream `ec58257` (openapi-eio's own IO), pinned | `6000155`, `3b0a64f`, `63b40e6`, `99178ec`, `697fe8d` | `test/io/test_logs_{lwt,cohttp,eio,async}` (plain HTTP: Eio over TLS still logs through `tls.tracing`, measured live, documented; below) (a recording reporter at Debug, counts only); `test/services/logging/test_loop_{lwt,eio,async,cohttp}` (four vectors: the transport, a client `~log` forwarded to Logs, `on_error` on failed writes, `on_error` after close; before: more than 5 requests in 1.5 s with each runner for the last three, Eio for all four, the token in 6; after: 1 request, `on_error` once; with cohttp every source kept, the mark alone); `test_logging_logs` (the filter) |
| 2 | BigQuery `load`: any 409 taken for its own job | fixed: read back only with the call's own random job id, and only a load into the call's table; a job id given that is taken fails with the 409 (as google-cloud-python's `query_jobs_insert`) | `fd9307b` | `test/services/bigquery`: yesterday's id (another table: was returned as success; the same table), a lost answer (503) then 409 (read back), a 409 whose job loads another table |
| 3 | Dot segments in ids and names | fixed: Pub/Sub and Secret Manager ids (no `/`, not `.`/`..`; full names without such segments), Storage object names (`check_object_name`, every object operation, `public_url`, signed URLs, with bucket names there), Logging log ids; the generated API: `Gcloud_runtime.path_segment`/`path_reserved` refused them until upstream's `ec58257` (pinned: removed) | `8227cb7`, `63b40e6`, `0ce0360` | `test/services/names` (Lwt with curl, Eio, against the fake): the review's examples, refused with `Invalid_argument` and no request (before: `GET .../tenant-b/secrets/db-password/...`, `DELETE /storage/v1/b/my-bucket/`, raw `..` with Eio) |
| 4 | Invalid UTF-8 in entries | fixed: U+FFFD for each invalid sequence, `Entry.to_raw` (all strings, payloads, HTTP request, resource) and `Structured.to_json` | `c89574d` | `test_logging_pure` "invalid UTF-8" |
| 5 | `Publisher.flush` waits for idle | fixed: epochs (messages per flush call); the Logging writer's `flush` had the same flaw (fixed: entries accepted and finished; `close` refuses new entries first) | `2c2b84a` | pubsub virtual: flush at 0.1 s while publishing for 5 s (returned after 5 s, now at once); logging: while another fibre adds |
| 6 | Ordering key after a handler failure | documented (mli, guide): the key's later messages are handled before the failed one comes again | `7937cd7` | pubsub virtual: `m000 m001 m002 m000 m001 m002` |
| 7 | A located client and APIs without regional endpoints | fixed in `Endpoint.resolve`: an API listing no regional endpoint at all stays global (IAM Credentials, IAM, Resource Manager, Cloud Tasks, Cloud Functions, Monitoring among the packaged); one listing some but not this location: `Invalid_argument` as before | `9273ca9` | `test_runtime` "Endpoint.resolve", `gen_test` |
| 8 | Unknown location, routing by name | fixed: `Invalid_argument` (the global endpoint would answer an error for a regional resource: checked live earlier for Secret Manager) | `9273ca9` | `test_runtime`, `gen_test` |
| 9 | `patch_of` without `~before`: read-only members | fixed: `Patch.diff ?omit` with the schema's read-only paths (nested too), given by the generator, with or without `~before` | `0b73637` | `gen/test/patch` (`id`, a nested `updateTime`) |
| 10 | Nits | Eio `add` after the switch finished: the writer closes, drops and reports (`373fbd2`); universe domains must be host names (`6bd646f`); `list_entries` filters must balance their parentheses outside strings (`3a8fb14`); `destroy_version` returns a version found destroyed or scheduled after `FAILED_PRECONDITION` (`82b6a33`); Pub/Sub `max_bytes` capped at 10 MB (`b31ecd3`); CI `opam-alone` (each package alone) and the spec-update PR fence (`0df0fa6`) | see commits | `test_logging_*` "add once the writer's switch has finished", `test_runtime` "universe domains", `test_logging_*` "filters with ~since", `test_sm_*` (a lost answer), `test_batching`; CI: written, not run |
| — | `test_media_lwt` killed by SIGPIPE | already fixed on main (`09ad323`: the fakes ignore it) | — | — |

Memory (rule since 2026-12-03: every build, test and check under a
cgroup limit, `systemd-run --user --scope -p MemoryMax=6G -p
MemorySwapMax=0` for builds, 2G for one program, with a timeout). Peak
RSS (`/usr/bin/time -v`) of the loop tests: broken (the guard removed or
before the fix) 17 MB Lwt, 19 MB Eio, 37 MB Async, 19 MB Lwt cohttp, each
under 4 s; fixed 17, 18, 37, 19 MB, 6 s (four scenarios of 1.5 s). The
`test/io` Logs tests 15 to 35 MB; the names tests 18 and 20 MB. The 46 test
programs of the suite run one by one from their directories (28f22df):
the largest `test_media_async` at 107 MB, then `test_media_eio` and
`test_media_lwt` at 74 MB.

Decisions. 1: the guard is in the writer, not the reporter (the reporter
does not know the runner); "while" a send is the send's own fibre and
what it starts, which each runner can mark (Lwt's key is captured by the
callbacks registered under it, the curl worker thread logs nothing; Async's
local likewise; Eio's binding is inherited by forked fibres), so other
fibres' messages are kept; `on_error` runs under the mark too (a
first version used a writer-wide flag, which dropped other fibres'
entries while an Eio `on_error` yielded: `test_logging_eio`, "an
on_error that yields", 1 request then 2). Assumed, not tested at this
pin: the Eio mark through `tls.tracing` with the filter off (the fake is
plain HTTP; not probed live: a failure would write tokens into Cloud
Logging). The source filter keeps transport details
out of Cloud Logging for the user's own requests too. 2: the caller's id
cannot be told from an earlier job, so it gets the 409 even when the
first attempt was its own (documented: `get_job`). 3: Storage refuses an
object named `.` or `..` (Storage documents them as invalid, and no
encoding survives curl or fetch, `%2E%2E` included: upstream checked
libcurl 8.20); bucket names are checked where the layer builds URLs
itself (public and signed URLs), not on every call (path_segment refuses
dot segments). 7: the location is a routing choice among regional
endpoints; with none listed, there is none to make. This relaxes the
earlier strict rule for the users' own calls too, not only the layers'
calls (the review's suggestion): a located client sends a user's IAM
Credentials or Resource Manager call to the global endpoint instead of
refusing it. The alternative (refuse, and route only the layers' own
calls globally) needs a mark on the operation that upstream's `op` has no
room for; to revert if the author prefers the error. A Discovery document
missing an API's regional endpoints would make it global silently: the
weekly spec update brings them. 8: a clear error before any request
rather than a server's.

`destroy_version`: that Secret Manager answers `FAILED_PRECONDITION` to
destroying a destroyed version is assumed (the review's "probably"; the
fake does so); not checked live.

Changed public signatures: `Gcloud_runtime` (aliases, below;
`Endpoint.check_universe`; `Patch.diff ?omit`); `Gcloud_logging.RUNNER`
(`own`, `in_own`: the three instances implement them);
`Gcloud_logging_logs` (`is_transport`, `default_filter`, `reporter
?filter`, `stdout_reporter ?filter`). Behaviours: the `Invalid_argument`s
above; `flush` semantics; `Patch` bodies.

## The runtime split (openapi-gen 8c9140e)

`Openapi_runtime` now holds what generated code needs; `Openapi_runner`
(`openapi-runtime.runner`) the runners' errors, credentials, requests,
retries, redirects, pacing, cache, logs, settings and `API`. Applied the
maintainer's patches (`gcloud-scratch/../openapi-scratch/runtime-split`):
2 with `git apply --3way` (`runtime/dune` merged by hand with the 4.14
`Compat` rules), 3 directly; its `.mld` edits are produced by `md2mld`
instead (a code span `Gcloud_runtime.Error` becomes a reference), since
the build promotes the pages from the Markdown. `Gcloud_runtime` includes
`Openapi_runtime` only and keeps the moved names as aliases: modules
`Retry`, `Redirect`, `Pacing`, `Cache`, `Log`, `Config`, `Env_api`,
`Default_api`, module types `IO`, `API`, types `message`, `http_request`,
values `poll_interval`, `default_user_agent`, `to_http`, `of_http`,
`rate_limit_headers`, `utc`, `failure_jsont` (`version` is gcloud's own,
as before). Not kept (gcloud has its own, as before): `error`, `Error`,
`pp_error`, `auth`, `with_headers`, `RUNNER`; the runner error's
constructors (`Transport`, `Status`...), reachable before as
`Gcloud_runtime.Transport`, are `Openapi_runner`'s; `Loop`,
`upload_content_type` were hidden. The runners' `.mli` name
`Openapi_runner.Retry.t` and the like (the same types). A guide example
uses the aliases (compiled). `uint32` parameters: `Profile.param_formats`
instead of the `uint32-parameter` renaming; `api/` regenerated: 1,698
files parsed and printed without docs, no difference (`.ml` included);
the docs differ by upstream's backslash fixes (`Markdown_odoc`). The
endpoint registry's lock is `Openapi_runtime.lock` (gcloud's `Compat`
unit removed; 4.14 set and js links checked).

## For upstream (openapi-gen)

1. openapi-lwt-cohttp: cohttp-lwt-unix's `Io` (`cohttp-lwt-unix/src/io.ml`
   34-73) logs every line written and read at `Debug`, source
   `cohttp.lwt.io` (`>>> %s`, `<<< %s`, `<<<[%d] %s`): with `Logs` at
   Debug a bearer token and the bodies reach the reporter, past
   `Log`'s redaction, as cohttp-eio's did before `ec58257`. Seen with a
   recording reporter (`test/io/test_logs_cohttp`, then expected as a
   known issue; fixed by openapi-gen `a3214d6`, the test now passes), e.g. `[cohttp.lwt.io debug] >>> Authorization: Bearer
   ya29.<MASKED>\r\nContent-Type: application/json\r\n...` and `<<<[68]
   {"name":...,"labels":{"k":"RESPONSE-BODY-MARKER"}}`. The same fix as
   for Eio (an IO without logging) would do.
2. Eio over TLS: the `tls` library's `tls.tracing` source hex-dumps
   every record at `Debug` (`Tls.Core.Tracing.cs`, `engine.ml`
   `application-data-out`, `application-data-in`, `wire-*`; and the
   handshake's traffic secrets): with `Logs.set_level (Some Debug)` the
   bearer token and the bodies reach the reporter, decrypted. Measured
   live with openapi-eio at `07887a9` (counts only, the hexdumps decoded in
   memory: the access token and the response body found;
   `gcloud-scratch/fix2/tls-eio-evidence.txt`). Not openapi-eio's code,
   but its users' exposure: worth a warning in its README, and
   `checks/robust`'s Eio run over TLS would show it (it is plain HTTP).
   The Lwt cohttp backend over ocaml-tls (conduit's choice) would log the
   same way: not measured.
3. `Openapi_runtime.lock`/`locked` (now documented) replace gcloud's copy.
4. The merge-patch port (`4bf4c75`): gcloud's `patch_of` now leaves out
   read-only members (finding 9, `Patch.diff ?omit` with the schema's
   read-only paths from the generator); the port should do the same, or
   the task replacing gcloud's patches by upstream's brings finding 9
   back. Done upstream (`75cae67`, `patch_read_only`), and gcloud uses
   it (`dev/notes/patch-constructors.md`). Since `534cb70` the generator
   computes the paths (a literal `~omit`; no public `patch_read_only`).

## Checks (2026-12-03, code of 7c677ea, then 28f22df; openapi-gen 07887a9)

Every command under a cgroup limit (6G builds, 2G programs, 8G the
all-documents run, no swap) and a timeout.

OCaml 5.4 (dune 3.24): in a fresh build directory, `DUNE_CACHE=disabled`:
`dune build @default @runtest` (46 test outputs; peak RSS 381 MB, the
compilers), `dune build @doc` (0 warnings), `@fmt`; `gen/gen-api.sh` twice
(the same md5 of every file of `api/`, `dune-project` and the API opam
files, as committed); `opam lint` (30 files). Each package alone (`dune
build -p P @install @runtest`, release profile) in a clean clone, against
openapi-gen cloned at `07887a9` and the packages before it installed in a
prefix: 30 of 30. All documents (`gcloud-scratch/fix2/scripts/genall_par.sh`,
the generator of 7c677ea, `gen/annotations`): 523 of 523 generated, the
usual 322 compiled, 0 failed (8.5 min; tree deleted). The 45 test programs
one by one (7c5f326): the largest at 107 MB.

OCaml 4.14 (`4.14.2` switch, dune 3.25; nothing installed there): the 4.14
set in the workspace (`--build-dir _build_414 --only-packages`, cache
disabled), `@install @runtest`: 24 test outputs, the Logs, loop and names
tests among them; each package alone as above against a 4.14 prefix
(openapi-runtime, openapi-gen, openapi-lwt, -curl, -cohttp at `07887a9`):
26 of 26; the checks' Lwt executables built.

Live, project of the brief, user credentials, both runners on 5.4:
`checks/auth/auth_check`, `checks/live`, `checks/auth/live_{lwt,eio}`
(impersonation and key sections skipped: not set), `checks/services/*`
(storage with Async too; 0 failures each), `checks/media` (all passed),
`checks/live_api` (0 failures), js_of_ocaml under node (`smoke`, `gzip`,
`storage_js`, `signing_js`: 28 vectors). These binaries were rebuilt
while the run went on: the first ones (auth, live, storage, Pub/Sub with
Lwt) are of `7c5f326`, the rest of `7c677ea` (in between: the project
check of Pub/Sub's listings and Logging's `list_logs`, tests, docs). On
4.14, Lwt, code of 7c677ea: `auth_check`, `checks/live`,
`checks/auth/live_lwt`, `checks/services/*` (0 failures each),
`checks/media` (all passed). No `gcloud-ocaml-check-*` resource left
(topics, subscriptions, snapshots, secrets global and regional, buckets
live and soft-deleted, Run services, datasets, logs).
Eio over TLS with `Logs` at Debug, one request: the token and the body in
`tls.tracing`'s hexdumps (counts only).

After `697fe8d` (`on_error` under the mark), again on `28f22df`: the
clean 5.4 build and tests (46 outputs), `@doc` (0 warnings), `@fmt`; the
46 test programs one by one (the largest `test_media_async`, 107 MB);
the wall-clock tests (`test_loop_*`, `test_logging_*`) 10 times each, 4 at
once, under the 2G limit: all as expected; each package alone, 30 of 30
(5.4) and 26 of 26 (4.14); the 4.14 set (24 outputs); live, the two
layers whose code changed after the first run: Logging and Pub/Sub, both
runners on 5.4 and Lwt on 4.14 (0 failures each). On 4.14 neither
`openapi_runtime.cmxa` nor `gcloud_runtime.cmxa` imports `Mutex`,
`Thread` or `Condition` (`ocamlobjinfo`): the lock change links without
threads (js_of_ocaml was not run on 4.14). `gen/gen-api.sh` and the
all-documents run: unaffected by the later commits (no generator change
after 7c677ea).

Not run: the workflows on GitHub (`opam-alone` and the fence written, not
run); OCaml 5.1; the cohttp backend live; `live.yml`.

# Review 3, fixed (2026-12-04)

The third review (`gcloud-scratch/review3/findings.md`, of `8ef2257`:
the consent flow, delegation, `with_fields`, base64url; ten items, none
important) fixed on branch `review3-fixes`, from `main` at `8ef2257`.
Each finding reproduced as a failing test first (the outputs before the
fix in `gcloud-scratch/fix3/before-*.txt`), then fixed; except 3, whose
fix is new functions (tested after), and 9, left to upstream. Every test is
bounded (deadlines on every socket, bounded loops) and run under a
cgroup memory limit.

| # | Finding | Status | Commit | Test |
|---|---|---|---|---|
| 1 | Listener: a peer's reset raised (ECONNRESET from the page's write, outside the loop's handler), leaked the accepted sockets, lost a valid code | fixed: any error writing but EAGAIN and EINTR means the peer is gone; the outcome computed is kept; every accepted socket closed on every path (`Fun.protect`) | `d974b13` | `test/consent` "peers resetting their connection" (RST by `SO_LINGER 0`, descriptors counted; before: raised, 2 and 1 descriptors left, the code lost) |
| 2 | `select` and descriptors >= 1024: EINVAL | fixed: no `select`; nonblocking sockets polled with a pause of 1 to 50 ms; the same limits and deadlines | `59f6584` | `test/consent/test_consent_fds` (1100 descriptors, a soft limit of 2048 raised by the rule if the hard limit allows, else skipped with a message on stderr; before: EINVAL) |
| 3 | Account substitution on shared machines | documented (notes, guide: what another user and a web page can do) and checkable: `Consent.grant.identity` (the ID token's claims, signature not checked: OpenID Connect Core 3.1.3.7, item 6), `Consent.check_login_hint` (fails closed) | `43dbb5e`, `2789b5b` | `test/auth` "the account that consented" (seven ID tokens, checks by e-mail and by `sub`) |
| 4 | A bare `GET /` (a web page's image) ended the flow | fixed: ignored; a `code` or `error` without `state` still ends it | `7aced51` | `test/consent` "requests to the listener" (before: failed, 400) |
| 5 | `load`: a directory raised, a FIFO blocked, any size read | fixed: a regular file of 64 KiB at most, opened without waiting, every failure an `Error` | `1b90022` | `test/consent` "the credential file" (before: `Sys_error` raised for a directory and a FIFO, 100 kB loaded) |
| 6 | An `impersonated_service_account` file's scopes overrode the caller's | fixed as google-auth 2.62.0: `of_file`, the caller's first (`load_credentials_from_file`); `default`, the file's first (`default()`); with `~subject`, the caller's | `a2b02ec` | `test/auth` "scopes of an impersonated file" (before: the file's everywhere) |
| 7 | `~subject` without `~scopes` delegated `cloud-platform`; `~subject:""` sent | fixed: refused before any request (`Invalid_argument` from the providers, `Invalid_credentials` from `of_file` and `default`) | `a2b02ec` | the same section (before: `cloud-platform` and `sub ""` sent) |
| 8 | `open_browser`: a non-executable `xdg-open` chosen; zombies | fixed: the first executable regular file of `PATH`; a thread reaps a command still running | `6948d72` | `test/consent` "open_browser" (before: EACCES twice, one zombie) |
| 9 | `Openapi_runtime.base64_decode` lenient | fixed upstream (openapi-gen `a5a8022`, pinned with `78bc31d`): a last group of one character, `=` before the end or more than two, padding not completing the group refused; CR and LF still skipped, bits left over not checked (the request's optional parts not taken) | — | openapi-gen's `test/test_runtime` (the request's vectors) |
| 10 | Nits | the `refresh_token` error's hint, reserved `~params`, `of_grant` with an expired first token (`d23e526`); cancellation of `wait` by closing the listener, `authorize ?listener`, the guide's runner examples (`6745713`, `2789b5b`); SIGPIPE blocked in the wait's own thread instead of ignored for the process (`88e91c7`) | see commits | `test/consent` (params; "SIGPIPE": the disposition read from `/proc` by another thread, a counting handler; "cancelling a wait"), `test/auth` (`of_grant` used late) |

Decisions, and the alternatives rejected (details in
`dev/notes/workspace.md`):

- 2: polling with a bounded pause, in one thread that owns every
  descriptor. Rejected: a thread per connection with `SO_RCVTIMEO`
  (`accept` ignores it on macOS and FreeBSD; stopping a blocked reader
  races with its `close`), `select` below 1024 only (two paths), a `poll`
  binding (a C dependency; no new opam dependency here). Cost: at most 20
  wake-ups a second while idle, up to 50 ms of latency.
- 10, SIGPIPE: the wait in a thread of its own that blocks the signal
  (POSIX: generated for the writing thread; discarded with it on Linux).
  Rejected: `MSG_NOSIGNAL` (not in `Unix`), `sigwait` in the caller's
  thread (can wait forever when the signal is pending for the process or
  recorded by the runtime). Checked by mutation: with the signal left
  unblocked in that thread, the test's handler runs once
  (`gcloud-scratch/fix3/mutation-sigpipe-unblocked.txt`).
- 10, cancellation: `close` from any thread; the waiting thread closes
  the socket itself. Rejected: a separate `cancel` (one more function for
  the same effect), a self-pipe (a descriptor to watch, and no `select`).
  Lwt's `detach` and Eio's `run_in_systhread` cannot be cancelled: the
  guide's examples wrap them (`Lwt.task` with `on_cancel`; a promise
  awaited by the fiber), Async with a `stop` deferred.
- 3: the check is explicit (`check_login_hint`), not automatic when a
  hint is given (a hint used only as a hint, without `openid email`,
  would fail); an ID token failing its checks gives no identity rather
  than failing the exchange (the refresh token is valid). Rejected:
  verifying the signature (JWKS: a fetch, RS256, for no gain over TLS).
- 7: the review's first option (require), as preferred; `of_file` and
  `default` without `~subject` are unchanged.
- 6: Python's two behaviours kept, `of_file` as `load_credentials_from_file`
  and `default` as `default()`; with `~subject` the caller's, since
  Python cannot delegate from this file type.

Changed public signatures: `Gcloud_auth.Consent` (`login_hint`,
`grant.identity`, `identity`, `check_login_hint`);
`Gcloud_auth_consent.authorize ?listener`. Behaviours: `wait` on a
closed listener returns the cancelled `Error` (was `Invalid_argument`),
a second concurrent `wait` is `Invalid_argument`; `close` during a wait
stops it; `Consent.start` refuses more `~params`;
`service_account`/`impersonated` raise `Invalid_argument`, `of_file` and
`default` return `Invalid_credentials`, for `~subject` without
`~scopes` or empty; `of_file`'s `~scopes` before an impersonated file's;
`gcloud-auth-consent` links `threads.posix`.

Checks, at `6d8c227`:

- OCaml 5.4, a fresh build directory, cache disabled: `@default
  @runtest` (50 test outputs, 1:42, 409 MB peak), `@doc` (0 warnings),
  `@fmt`, `opam lint` (34 of 34).
- Each package alone (`dune build -p`, `@install @runtest`, against
  openapi-gen `53389ad` installed in a prefix): `gcloud`,
  `gcloud-auth-service-account`, `gcloud-auth-consent`, the eight APIs
  of the runners' tests, `gcloud-lwt`, `gcloud-eio`, `gcloud-async`.
- OCaml 4.14 (`4.14.2` switch): the 30 packages for 4.14,
  `--only-packages`, `@install @runtest` (28 test outputs).
- js_of_ocaml: `checks/js` (`smoke`, `gzip`) and
  `checks/services/storage/js` built; `gcloud.auth` links neither `unix`
  nor threads.
- The new and changed tests 20 times each, two at once, under 2 GB:
  `test_consent`, `test_consent_fds`, `test_auth` and its Lwt, Eio and
  Async runs. No failure, no difference. Timing assertions, maximum of
  20 against the limit: the deadline 0.300 s (2 s), a close from another
  thread 0.216 s (1 s), `load` 0.000 s (0.5 s), `open_browser` 0.053 s
  (3 s), with a command running on 2.024 s (3 s), the reaping 0.034 s
  (1 s). Peak RSS: `test_consent` 12 MB, `test_consent_fds` 7 MB, the
  runners' auth tests 22 to 40 MB.
- Not checked: macOS (`open`, `accept` on a nonblocking socket, the
  SIGPIPE mask); the guide's runner examples are compiled, not run.

## For upstream (openapi-gen): base64 decoding (finding 9)

Done upstream (`a5a8022`), as the table says; the request as it was:

`Openapi_runtime.base64_decode` (`runtime/openapi_runtime.ml`, 436-456 at
`53389ad`), used for every `format: byte` member and, through
`Gcloud_runtime.base64url`, for Gmail's `raw` and `data` and Drive's
thumbnail image, accepts malformed input silently: `=` anywhere is
skipped (`"YQ==YQ=="` gives `aa`), a final group of one character is
dropped (`"Y"` gives the empty string), the bits left over are not
checked, CR and LF are skipped, and the two alphabets may be mixed in one
value. The request: keep accepting either alphabet and padding or none
(proto3's JSON mapping requires parsers to accept both alphabets, with
or without padding), but reject (an error naming the member) a final
group of one character, `=` anywhere but at the end, more than two `=`,
padding that does not complete the last group, and CR or LF (JSON
strings from Google have none); optionally, non-zero bits left over in
the last group (Go's `encoding/base64` Strict mode; Google's encoders
write them as zero). Test vectors: the review's (`-_8`, `-_8=`, `+/8=`,
`+/8`, `YQ`, `YQ==` accepted; `Y`, `YQ=`, `YQ==YQ==`, `Y Q`, `YR==`
refused, the last only in the strict option). gcloud's members are not
affected in practice: the values come from Google's servers, which encode
canonically; the leniency only turns a corrupted value into wrong bytes
instead of an error. Not a security issue (no value of an attacker's is
decoded, and none is sent: gcloud encodes).


# Review 4, fixed (2026-12-04)

The fourth review (`gcloud-scratch/review4/findings.md`, of `f9df174`:
the Firestore and Datastore layers; two important findings, four minor,
six nits) fixed on branch `review4-fixes`, from `main` at `d9cc8bf`,
then rebased onto `ba6d0fe` (openapi-gen `78bc31d`; `api/` regenerated
after the rebase, not merged). Each finding reproduced as a failing test
first (outputs before the fix in `gcloud-scratch/fix4/before-*.txt`),
then fixed; 10 and 12 partly documentation.

| # | Finding | Status | Commit | Test |
|---|---|---|---|---|
| 1 | Datastore: a read-write transaction whose body makes no mutation never ended (its read locks held until it expired) | fixed: the commit is always sent, read-only transactions included, as Google's clients do (google-cloud-go `datastore/transaction.go:432-456`, python-datastore `transaction.py:308-345`); a rollback instead was rejected (not what the clients do) | `f06c6f7`, `da02539` | `test/services/datastore` "a body without mutation, then a write outside" (before: the fake's lock, ABORTED); live, PESSIMISTIC database: a transaction left open after a read (through the generated layer), then a plain write: ABORTED "too much contention" after 19.6 s (both runners); a body without mutation, then a write: ok in 0.1 s; a read-only transaction's commit: accepted |
| 2 | Firestore: explicit orders not completed with inequality fields; `fold_query` and document cursors skipped or repeated documents | fixed: completion as the StructuredQuery reference's `orderBy` says (the missing inequality fields by path, then `__name__`, in the last order's direction); `fold_query` sends the completed orders from page 1 | `3670441`, `382b716` | `test/services/firestore` "orders completed with inequality fields" (four cases, run_query, pages of 1 and 2, `start_after_document`, `end_before_document`, `limit_to_last`; before: d1 lost by pages of 1, d4 twice descending); live (opt-in, four composite indexes, ready in 393 to 403 s): the four cases' results as documented and identical through run_query, pages of 1 and 2, both document cursors and `limit_to_last` |
| 3 | Firestore: the project id raw in hand-built paths | fixed both ways: checked (Resource Manager's syntax: lowercase letters, digits, hyphens not at either end; a `domain:` prefix; length and first letter not checked, for older ids and project numbers) and encoded as the generated operations encode it | `629a353` | `test/services/firestore` "project ..." (14 ids; before: `a?b`, `a#b`, a newline, `a%2Fb` raw in the path) |
| 4 | The generated stream operations dropped a mid-stream `{"error"}` element; `run_stream` skipped one not read strictly | fixed: `Gcloud_runtime.stream` (runtime), the generator's codec of streaming methods (`gen/`), `api/` regenerated (Firestore's four streams), an error answered 200 mapped to `Api`; `run_stream` tests for the member | `cc77515` (runtime), `658b423` (gen), `a19ed0a` (api), `2248332` | `gen/test` "an error after an item"; `test/test_runtime` "stream:"; `test/services/firestore` "the generated run_query, an error after the first result" (before: 2 elements, no error) and "an error not read strictly" (before: skipped) |
| 5 | `batch_write`: writes without an answer read as successes | fixed: one status and one result per write, or an unexpected response | `df9b2fa` | `test/services/firestore` "batch_write, ..." (three short answers; before: 2 answers each) |
| 6 | A `Tx` handle used after its transaction ended: writes dropped | fixed, both layers: a flag set when the body returns or fails, before the commit or rollback; `Invalid_argument` for any use after; use from other fibres during the body allowed and documented; nested transactions documented (independent, may wait on the outer one's locks), not refused | `31938c6` | both scenarios "after the end" (before: `Tx.set` ok and dropped; reads sent with an ended transaction); live (Datastore): `Invalid_argument` |
| 7 | The protected rollback bounded by retries, not 10 s | fixed, both layers: `~retry:Retry.none`, one attempt of at most 10 s (a token refresh aside); documented | `b22a90e` | both pure tests, "the protected rollback, on a virtual clock" (a runner whose server answers each attempt at its timeout with a 429 and Retry-After 60; before: 3 attempts, 150 s; after: 1, 10 s) |
| 8 | `Gcloud_runtime.double`: "1e400" read as infinity | fixed: a decimal beyond the range refused (number or string), as protobuf-java's `JsonFormat.parseDouble` (BigDecimal range check); below the range, 0 or a subnormal, as there and in Python's `json_format._ConvertFloat` (which, for a string, takes Python's `float`, so accepts `"1e400"` as infinity: the two references differ, Java's taken) | `50e5ab0` | `test/test_runtime` "== doubles" |
| 9 | `run_gql`: literals allowed by default; a name bound twice overwrote | fixed: `allow_literals` false (the API's default), duplicates `Invalid_argument` | `3b546ff` | `test/services/datastore` (the fake refuses literals unless allowed); live: `LIMIT 2` refused by default, "Disallowed literal: 2." |
| 10 | Datastore `meaning` dropped; one mixed-flag array failed a whole lookup or query | `meaning` still dropped, documented from the sources (NDB `model.py`: compressed `BlobProperty` 22 with zlib, `UserProperty` 20; python-datastore `helpers.py`: meanings written back for values unchanged), the mask as the way to keep it (live: a masked upsert kept meaning 22, a whole one dropped it); a mixed array reads as indexed | `120fb82` | `test/services/datastore` pure "an array of indexed and unindexed elements" (before: an error) |
| 11 | The jitter's lazy shared `Random.State` | fixed: `Gcloud_runtime.rng ()`, the domain's own | `84b0984` | `test/services/runner` (4 domains, 10,000 delays each; the race did not show before in 20 runs: fixed by construction) |
| 12 | Guides silent on billing | the free tier (one database per project, from the quotas page) in both guides | `de0d192` | — |

Not reviewed, checked now:

- A caller's headers cannot displace Datastore's routing header: the
  layer's functions take no headers and its runner signature has none;
  every request of the fake scenario carries it exactly once (`695ecd8`).
  With openapi-gen `78bc31d`, client headers would replace an
  operation's (`dev/notes/port.md`); gcloud's clients set none.
- Commit limits: Firestore's quotas page gives no maximum number of
  writes per commit (10 MiB a request, 500 field transforms a document);
  Datastore's limits page none of mutations (10 MiB a request and a
  transaction, 1,000 keys a lookup, 500 property transforms). The
  `.mli`s' wording stands.
- Nested transactions: documented (above, 6).

Decisions:

- 1: commit, not rollback. Both end the transaction; the clients commit
  (an empty commit is cheap and also validates a read-write
  transaction's reads in optimistic mode), and a rollback is not
  idempotent.
- 2: the completed orders are sent from the first page, so that every
  page and cursor agrees with one order. The fake models Standard
  edition only.
- 4: the generator's change is the smallest: a `Custom_response` for the
  annotations' streaming methods; the codec is the runtime's. An error
  element beyond the 64 KiB of body the runners keep for errors is
  reported as an unexpected response naming it, not as `Api` (the layer's
  `run_stream` reads the whole body and gives `Api`).
- 8: doubles of the other APIs. Non-finite values are written as
  proto3 JSON's strings for every API (before this branch, `null`).
  Known to accept them: Firestore and Datastore (live: NaN and the
  infinities stored and read back). Not verified, and not restricted:
  BigQuery (6 schema files with doubles), Cloud Tasks (1), Compute
  (12), Drive (3), Logging (2), Monitoring (3), Cloud Run (3), Sheets
  (4); all are served through Google's API front end, whose REST layer
  parses proto3 JSON for the APIs with protos, but BigQuery v2, Compute
  and Drive have their own JSON histories. The risk: such an API
  answering 400 for a non-finite value, where `null` was read as "not
  set"; never a different value stored. No live check (it would need
  writes in those APIs). (2026-12-04: BigQuery tried, a view's privacy
  policy: the strings are parsed (`"abc"` gives 400 `TYPE_DOUBLE`), the
  values refused as `-1` is, with a 500:
  `dev/notes/services-bigquery.md`.)
- 10: `meaning` not kept on values: the value type would need a field
  for it on every value, or the entity a table of meanings with the
  values read (python-datastore's), to write them back only for values
  unchanged; the mask keeps them server-side instead. The mixed array as
  indexed rather than unindexed: written back, an element too long for
  an index fails loudly, where unindexed would silently remove the index
  entries of the others.

## Checks (2026-12-04, review4-fixes on ba6d0fe, openapi-gen 78bc31d)

Gates, on a fresh clone of `144e4a2` (OCaml 5.4, `DUNE_CACHE=disabled`,
openapi-gen `78bc31d` from a clone of its own):

- `dune build @default @runtest`: ok; `@doc`: 0 warnings, 0 errors;
  `@fmt`: ok; `opam lint`: clean; no file changed by the build.
- `gen/gen-api.sh` twice: no change either time.
- Packages alone (`dune build -p`, against a prefix of their
  dependencies, each built alone too, `gcloud` among them):
  `gcloud-api-firestore` (`@install`), `gcloud-gen`, `gcloud-services`,
  `gcloud-services-lwt`, `-eio`, `-async` (`@install @runtest`): ok.
- OCaml 4.14 (switch 4.14.2), the usual set: ok (the domains test is
  enabled from 5.0 only).
- The new and changed tests 10 times each (`test_fs_{lwt,eio,async,pure}`,
  `test_ds_{lwt,eio,async,pure}`, `test_runner_domains`, `test_runtime`,
  `gen_test`): identical outputs, at most 42 MB and 1.2 s a run.
- `test_logging_lwt`'s stray write: not seen in any of these runs.

Live, `<test-project>`, each check in a named database of its own,
created and deleted by the check, its absence verified by name:

- Firestore, Lwt and Eio, with `GCLOUD_CHECK_FIRESTORE_INDEXES=yes`:
  0 failures each; the four composite indexes ready 403 s and 393 s after
  the start; the four order cases as above.
- Datastore (Datastore mode, PESSIMISTIC), Lwt and Eio: 0 failures
  each; the cases of 1, 6, 9 and 10 as in the table (the open
  transaction's write ABORTED after 19.6 s in both). A first Lwt run
  failed its cleanup (ABORTED, three kinds left in the database, deleted
  with it): the demonstration of 1 had left its transaction open, its
  lock held; the check now rolls it back, and the reruns are those
  above.

# Review 5, fixed (2026-12-05)

The fifth review (`gcloud-scratch/review5/findings.md`, of `b443be0`:
the Vertex AI layer; two important findings, seven minor, six nits)
fixed on branch `review5-fixes`, from `main` at `63db1b0`, rebased onto
`6508c7d` (the package trim). Each finding has a test in
`test/services/vertexai` that failed before the fix: run against the
unfixed layer (outputs in `gcloud-scratch/r5/before/`), or, for the
tests of new arguments (`?timeout`, `chat_stream'`), against the fixed
layer with only the finding's hunk reverted. The review's experiments
were run again (their copies adapted where the API changed: `?timeout`
variants, `protect` in the scripted runner, one 500 where three were
scripted, the unlisted location sent to the fake).

| # | Finding | Status | Test |
|---|---|---|---|
| 1 | Eio: a cancelled send left the conversation busy for good (`catch` skips its handler on `Cancelled`) | fixed: `Gcloud_runtime.RUNNER.protect` (`Lwt.finalize`, `Fun.protect`, `Monitor.protect`; the hand-written test runners too), the flag cleared there | "cancellation": a send, a function loop in its handler, a streamed send cancelled, then a send (before, Eio: "a send of this chat is running" three times) |
| 2 | No timeout per call; a slow generation aborted by the client's 60 s and generated three times | fixed: `?timeout` on every function; 600 s by default for a generation (per attempt: the whole answer, or each read of a stream, the consumer's time included); a generation retried only on 429, a rate limit's 403, 503, 408 (and those error events before the first chunk), never after a transport error, a timeout, a 500, 502 or 504; `count_tokens` and the embeddings as idempotent requests | "timeouts and retries" (reverted hunks: the client's 0.3 s timed the generation out, a held answer was sent 5 times, a stream 3, a 500 retried); `test_vx_pure` retry table (before: transport errors and 5xx retried); experiment 1: requests 3, after 1 |
| 3 | `events` went on after a failure; a consumer reading on recorded a partial turn | fixed: sticky failure (every later read raises it), nothing recorded once a read failed; the Lwt stream is not closed (a closed stream would read as a normal end to a consumer that catches the error) | "a failure in a stream is final" (before: "partial / 503 / after the error / end", the turn recorded) |
| 4 | Function answers dropped when their request failed (handlers run again); an empty reply left the calls pending and the next send malformed | fixed: each answer kept in the conversation as its handler returns, re-sent on resume without running the handler; the turn of answers recorded once accepted (2xx), even with an empty reply (`pending_calls` empty, the history ending with the answers) | "function answers" (before: handlers ran 2+2, charged twice, pending 2 after the empty reply, the next send with 3 turns) |
| 5 | A streamed turn lost when the consumer stops at the finish reason; Async's release asynchronous | fixed: recorded when the consumer's function is determined if the finish reason (or the end) was delivered and no read failed, every runner; Async's release documented, `chat_stream'` returns a deferred for it | "a streamed turn stopped at its finish reason" (before: history empty), "the instance's chat stream left" (reverted hunk: not recorded); experiment 5b with `chat_stream'`: the send after the release succeeds |
| 6 | Eio's `Seq.t` one-shot | `Seq.memoize`: traversable again; it keeps the chunks read while reachable (bounded by the answer), documented, one fibre at a time | "the instance's stream looked at first" (before, Eio: `b|c`) |
| 7 | 64 MiB events: about 350 MB for one; the counter reset by a read completing any event | fixed: 16 MiB, the count exact (fed line by line); measured: 15 MiB of text, 93 MiB of heap, 85 MB RSS; a 60 MiB event refused at 31 MiB of heap (before: 372 MiB) | `test_vx_pure` "an event, then 17 MiB without end in the same reads" (before: a JSON error at the end of the 17 MiB) |
| 8 | The stream classification re-implemented `run`'s without headers; the 403 sentence | fixed: `Gcloud_runtime.failure_verdict`, the classification `run` uses, with the failed response's headers (`with_response_body`'s `?on_response`), shared with `Gcloud_media` (its download retries now read a 503's `Retry-After`); the sentence: no 403 but a rate limit's | `test_vx_pure`: a 503 with `Retry-After: 0.25` (slept 0.25), a 429 with `RetryInfo` 0.125 s, the verdict table; `test/media`: a download's 503 with `Retry-After: 0.25` |
| 9 | An unlisted location failed at call time with an undocumented `Invalid_argument` | fixed: a region's name goes to `L-<root host>` when the API lists locational endpoints all of that form (`aiplatform` only among the repository's bindings: Cloud Run's document has such endpoints but is not served by name); any other location refused by `Gcloud_vertexai.model`, documented. Deviation: an unknown multi-region (`asia`) is refused rather than sent to `asia-aiplatform`, which is not how multi-regions are served (`eu-aiplatform` answers 404) | "locations" (before: `Invalid_argument` from the runtime at call time); `test_runtime`, the new cases |
| 10 | An empty `data:` event fails the stream | fixed in the layer: an event whose data is empty or blanks (a keep-alive) is skipped before decoding; not an upstream bug (below) | `test_vx_pure` "empty and blank events between two chunks" (before: "Expected JSON value but found end of text") |
| 11 | A body ending mid-event before the first chunk | not retried (as a transport error at that point now), message "the stream ended in the middle of an event: ..." | `test_vx_pure` "the body ending in its first event" |
| 12 | "billed twice" | the guide and the `.mli` rewritten (a generation retried only when the server did not do the work) | — |
| 13 | The check printed Google's messages verbatim | the project id as `PROJECT`, `projects/<digits>` as `projects/NUMBER` | checked on sample messages |
| 14 | CI and spec-update hard-coded the subset; no re-prune check; the label | the directories from `gen/subsets` and the label: done on `main` meanwhile (`6508c7d`: a subset's interfaces counted under its directory, `services/vertexai/api`, checked on sample status lines); added: a CI step pruning each subset's document again with its methods file, which must not change | the step run on the 8 subsets (unchanged), and with a method added to `aiplatform.v1`, one removed from it and one from `drive.v3` (each fails) |
| 15 | `c_busy` not atomic | `Atomic.compare_and_set`; a `Chat.t` documented as one domain's | — |

Cancellation audit (decision 1: every `catch` used for cleanup in
`services/` and `runtime/media`), each fixed with `RUNNER.protect` and an
Eio test that failed before: the conversation flag (`exclusive`) and the
streamed turn's recording (`send_stream`), above; the Logging writer's
`kick` (a write's fibre cancelled with the writer's switch left
`sending` set: a flush from outside waited for good; now the batch is
dropped, reported, and the writer dead: `test_logging_eio`, "the
writer's switch failed during a write", before "still waiting after
1 s"); the Pub/Sub publisher's `send` (its messages' promises and
`flush` waited for good; now they fail with `Closed`, the publisher
closed), the subscriber's `run_handler` (the handler still counted
running, its ordering key busy; now released) and `request` (an ack
request still counted: `stop` waited for good): `test_ps_eio`, three
cases, before "still waiting after 1 s", "running 1", "still waiting
after 1 s". The Pub/Sub test harness's `protect` was over Eio's
`catch`, so skipped on a cancellation: now its base's `Fun.protect` or
`Lwt.finalize`. Checked and fine: Datastore and Firestore transactions
(`on_failure` under `Cancel.protect`), BigQuery, Storage, Secret
Manager, `Helpers.wait`, the media upload sessions; Pub/Sub's other
`catch`es convert errors to values, no cleanup.

Also tested: `test_runtime`, an unlisted region's name (Vertex AI's
`mars-north1` at `mars-north1-aiplatform`; `mars-north01`,
`Europe-west1` and Secret Manager's `mars-north1` still refused);
`test/media`, a download answered 503 with `Retry-After: 0.25` sleeps
0.25 s (with the hunk reverted, the backoff's delay).

Decisions:

- The generations' retries are the layer's loop over
  `with_response_body`: `run`'s `~idempotent` retries transport errors
  all or none, and a Google error body turns a rate limit into `Api`,
  which loses `Retry-After`; hence `on_response`. Side effect: these
  retries emit no runner `Log.Retry` event.
- The Lwt stream stays open after a failure (sticky reads instead).
- An empty reply to function answers: the history ends with the answers
  and the next turn follows them (Vertex accepted it live).
- A `send` of other parts while answers are kept drops them once the
  server has answered.

## An empty `data:` event (nit 10)

For the input `data:\n\n`, `Openapi_runtime.Sse.feed` returns an event
with `data = ""`, as the WHATWG HTML specification has it ("Interpreting
an event stream"): a `data` field appends its value and a line feed to
the data buffer, so the buffer holds `"\n"`; dispatch step 2 drops an
event only when the buffer is empty (a block with no `data` line), and
step 3 removes the trailing line feed: the event is dispatched with the
empty string. The review's note took it for an upstream bug; it is not.
The consumer must skip it: `Gcloud_vertexai`'s `events` decoded each
event as JSON and failed the stream ("Expected JSON value but found end
of text"). Fixed (on `docs-pass`, after `6655770`): an event whose data
is empty or only blanks (space, tab, CR, LF) is skipped before decoding;
`test_vx_pure`, "empty and blank events between two chunks" (`data:`,
`data:  ` and two empty `data:` lines between two chunks: both chunks,
no error). Gemini sends none; seen with a scripted stream only.

## Checks (2026-12-05, review5-fixes on 6508c7d, openapi-gen 7668ce7)

- OCaml 5.4: `dune build @install @runtest @fmt --force` (`TERM=dumb`):
  ok; `@doc`: 0 warnings; `gen/gen-api.sh`: no change.
- OCaml 4.14 (switch 4.14.2), CI's set (`OCAML_414` and the eight
  `gcloud-api-*`), `dune build -p ... @install @runtest`: ok.
- Packages alone from a `git archive` (`dune build -p P @install
  @runtest`, a fresh `_build` each, dependencies installed in a scratch
  prefix, openapi-gen's from an archive of `7668ce7`): `gcloud`,
  `gcloud-services`, `gcloud-services-lwt`, `-eio`, `-async`: ok.
- `test_vx_{pure,lwt,eio,async}` 20 times each and 10 times under CPU
  load: identical; at most 39 MB and 3.7 s a run. Lwt and Eio give the
  same output, Async the same but one line for the cancellation cases.
- After the audit's fixes (rebased tree): the 5.4 gates (`@default
  @install @runtest @fmt --force`, `@doc` 0 warnings, `gen/gen-api.sh`
  no change), the 4.14 set and the packages alone again: ok. The tests
  of the changed layers (`test_logging_{lwt,eio,async}`,
  `test_ps_{lwt,eio,async}`, `virtual_{lwt,eio}`,
  `test_media_{lwt,eio,async,cohttp}`, `test_runtime`) 20 times each and
  10 times under load: identical.
- Live, the test project, `checks/services/vertexai` once with Lwt, Eio
  and Async: all passed, 13 requests a run, 661 to 695 tokens; and 3
  requests to see how Vertex takes the turns after function answers
  (both forms answered). No token nor project id in the logs.

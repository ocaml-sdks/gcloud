# Phase 2: authentication (2026-12-01)

Application default credentials (ADC), written once over the runners' I/O
(PLAN §2, Phase 2). First written against local fakes only; then checked
live with user credentials (`gcloud auth application-default login`, quota
project set): see "Live", which says what was verified live and what was
not.

## Result

| Step | State |
|---|---|
| 1. User credentials (`authorized_user`), their ID token | done, verified live |
| 2. Metadata server (token, project id, email, ID token, universe, detection) | done |
| 3. Service-account keys (JWT grant, self-signed JWT) | done, in `gcloud.auth-service-account` |
| 4. Default chain, project id, quota project | done, verified live (well-known file) |
| 5. Impersonation (`generateAccessToken`, `generateIdToken`, the file type) | done |
| 6. Workload identity federation | file and URL sources, STS, impersonation, `external_account_authorized_user`; executable and AWS sources parsed, fail with `Unsupported` |
| 7. Verification against sources | done (below) |

## Layout

- `runtime/auth/` (`gcloud.auth`, `Gcloud_auth`): pure parts (credential
  files, where ADC looks, JWT encoding, RFC 3339), and `Make (Io)`: the
  providers, the cache, `authorize` (the 401 retry), `default`. No
  dependency beyond what `gcloud.runtime` has.
- `runtime/auth/service_account/` (`gcloud.auth-service-account`): PEM
  parsing and RS256, from `mirage-crypto-pk`, `x509`, `mirage-crypto-rng`
  (+ `.unix`, to seed the RNG RSA blinding needs). All installed in the
  switch; nothing was installed. ADC gets it as `~signer_of_pem`, an
  argument rather than a registration at link time, which a library left
  unreferenced would skip.
- `Gcloud_lwt.Auth`, `Gcloud_eio.Auth`, `Gcloud_async.Auth`: `Make`
  applied. Each runner adds `http` (how providers send requests) and
  `Client.of_credentials` / `Client.default`.
- `Gcloud_runtime.error` has a third case, `Auth of auth_error`.

## Decisions

- **No change in the Cloudflare worktree.** The runners already take
  credentials per call, and an operation's headers replace the
  credentials' (`Cloudflare_runtime.to_http`). The gcloud client therefore
  asks the provider for a token, adds `Authorization` (and
  `x-goog-user-project`) to the operation's headers, and runs it. A 401
  (`Api`, `Status` or `Unexpected` with status 401: the runners do not
  retry it) invalidates that token and runs the operation once more.
  PLAN §2's provider hook in the runner interface is not needed for
  `run`. Streamed downloads and uploads (Phase 3) can use the same route.
  Superseded on branch `credentials-provider` (2026-12-04, openapi-gen
  `1f712be`, not pinned yet): the runners ask `Auth.credentials_provider` per
  attempt and resend after a 401 themselves (`port.md`, "Credentials
  providers").
- **Token endpoints through the runner.** `http.send` is the runner's
  `run` of an operation with the full URL as `base_url`, an empty path and
  a `Raw` response; never the client's base URL (an emulator's). Error
  statuses come back as the runner's error, which keeps the body but not
  the headers: errors are decoded from the body (OAuth's
  `{error, error_description}` or Google's `{error: {status, message}}`).
  Retries: 3 attempts on 408, 429 and 5xx (the runner's backoff); 5 for
  metadata reads; detection as below. Logs show URLs, never headers or
  bodies.
- **The cache** (`credentials`): renewal 225 s before expiry
  (`refresh_margin`, Python's `REFRESH_THRESHOLD` and Go's
  `defaultExpiryDelta`); callers within the margin wait for the refresh
  (Python's default; Go refreshes in the background). One refresh in
  flight: with Lwt and Async, callers share the refresh's promise (as
  smaws's `cached`), each through `Lwt.protected`, so that a caller giving
  up does not cancel it for the others; with Eio, an `Eio.Mutex` and a
  second check after taking it (as `smaws_eio`). If a refresh fails while
  the token is still valid, the token is kept and no refresh is tried for
  15 s (smaws's `retry_cooldown`); the same cooldown applies when a
  refresh returns a token already within the margin (a metadata server
  may hand back the token it has). `invalidate t` drops the token only if
  it is still the current one, so N concurrent 401s cause one refresh. A
  token without expiry (`expires_in` absent) is used until a 401, as in
  Python.
- **Scopes.** Default `cloud-platform` for service accounts,
  impersonation and federation. Not sent for user credentials (the grant
  keeps the login's scopes; Python's `default()` loads them without
  scopes on purpose) nor to the metadata server (the instance's are used)
  unless given. Python's ADC applies no default scope at all; client
  libraries pass `cloud-platform`. Live: a `scope` in the refresh-token
  grant must be among the scopes granted at login, literally (a narrower
  scope that `cloud-platform` implies is refused with `invalid_scope`),
  so `default` rightly sends none.
- **Service-account keys.** Token grant with `aud` =
  `https://oauth2.googleapis.com/token` (Python's constant, even when
  `token_uri` differs; the request goes to `token_uri`). In another
  universe, a self-signed JWT with `scope` (Python forces
  `always_use_jwt_access` there). AIP-4111 recommends self-signed JWTs by
  default; Python only uses them when a client library passes an
  audience: we follow Python, and expose `self_signed_jwt` (audience or
  scopes). The `kid` is `private_key_id`.
- **Impersonation from a file**: the source credentials are given the
  `iam` scope (Python's `_IAM_SCOPE`; user credentials ignore it); the
  target is what lies between the last `/` and `:generateAccessToken`.
  `delegates` is omitted when empty (Python sends `null`).
- **Federation.** STS form fields as RFC 8693; `options` (workforce pools
  without a client id: `{"userProject": ...}`) is percent-encoded before
  the form encoding, as Python and Go do. Client id and secret by HTTP
  basic authentication. With impersonation, STS is asked for the `iam`
  scope (Python; Go asks for `cloud-platform`). `expires_in` is required
  in STS answers (Python fails without it).
- **Project id**: `GOOGLE_CLOUD_PROJECT`, `GCLOUD_PROJECT`, then the key's
  `project_id`; for gcloud's file (also when
  `GOOGLE_APPLICATION_CREDENTIALS` names it, as in Python), the active
  gcloud configuration's `[core] project` (`CLOUDSDK_CORE_PROJECT`, else
  read from `$CLOUDSDK_CONFIG/configurations/`, where Python runs `gcloud
  config get project`); for the metadata server, `project/project-id`. Not
  for `external_account` (Python asks Cloud Resource Manager) nor
  `external_account_authorized_user`: none. The file's `quota_project_id`
  is never the project id.
- **Quota project**: the `~quota_project` argument, then
  `GOOGLE_CLOUD_QUOTA_PROJECT`, then the file's `quota_project_id` (not
  read from service-account keys, as in Python).
- **Universe domain**: recorded (`universe_domain`), used for IAM and STS
  host names; user credentials outside `googleapis.com` fail
  (`Unsupported`), as in Python. The metadata server's universe is
  readable (`Metadata.universe_domain`) but not fetched by `default`.
- **Metadata detection.** Python's `is_on_gce` is `ping() or
  google_dmi()`: `GET http://GCE_METADATA_IP` (default `169.254.169.254`)
  answered with 200 and `Metadata-Flavor: Google`, within
  `GCE_METADATA_TIMEOUT` (3 s), in `GCE_METADATA_DETECT_RETRIES` (3)
  attempts with backoff (1 s, 2 s); else, on Linux, a DMI product name
  starting with `Google`. Off Google Cloud, where the address is dropped
  silently (as on this machine's network: `curl` waits for its timeout),
  `is_on_gce` took 12.0 s (measured: google-auth 2.62.0, bundled with
  Cloud SDK 594.0.1), ours 10.4 s before the change. Go
  (`compute/metadata`, `OnGCEWithContext`; read, not run) trusts
  `GCE_METADATA_HOST`, and otherwise races the HTTP probe (2 s dial
  timeout) with a DNS lookup of `metadata.google.internal.` and, without a
  DMI hint, takes the first answer; the lookup fails here in about 50 ms
  (`getent hosts`). Ours
  (2026-12-01), with the I/O signature having no race: `NO_GCE_CHECK=true`
  → false; a Google DMI product name → true without a request (Python's
  answer whatever its ping says); else the probe of `GCE_METADATA_IP`,
  with Python's 3 s × 3 where `K_SERVICE`, `CLOUD_RUN_JOB`,
  `FUNCTION_TARGET` or `GAE_SERVICE` is set (Cloud Run, Functions, App
  Engine, where the DMI may not be readable; names and that assumption
  from memory of their runtime contracts, not fetched), else 1 s × 1; explicit
  `GCE_METADATA_TIMEOUT` / `GCE_METADATA_DETECT_RETRIES` win. Measured off
  Google Cloud: 10.4 s → 1.08 s (`auth_check`, no credentials). The
  trade-off: where there is no DMI hint and none of those variables
  (Windows VMs on Compute Engine, where the DMI is not read; any other
  such environment), a metadata server slower than 1 s on the first try
  is not detected (set `GCE_METADATA_DETECT_RETRIES` or
  `GCE_METADATA_TIMEOUT`), where Python would retry twice. Not run on
  Google Cloud.
  Metadata reads go to `GCE_METADATA_HOST`, `GCE_METADATA_ROOT`, else
  `metadata.google.internal`, and their answers must carry
  `Metadata-Flavor: Google` too.
- **Clock**: `Unix.gettimeofday` by default (the runners link `unix`);
  tests and `checks/auth` inject one.
- **`external_account_authorized_user`** (workforce identity federation
  users), from Python's `external_account_authorized_user.py` and
  `oauth2/sts.py` and Go's `externalaccountuser`: `refresh_token`,
  `token_url`, `client_id`, `client_secret` required (Python's
  `can_refresh`, Go's `validate`); `POST token_url` with
  `grant_type=refresh_token&refresh_token=...` and HTTP basic client
  authentication; `expires_in` required (Python fails without it); a
  rotated refresh token is kept. `token`/`expiry`, `token_info_url`,
  `revoke_url` ignored; project id none (Python's `get_project_id`
  returns `None`). Fakes only: no workforce pool here.
- **ID token of user credentials**: the `id_token` of the refresh-token
  grant's answer (Python's `Credentials.id_token`); present because
  gcloud's login asks for `openid`. Audience: the OAuth client id (gcloud's),
  so it suits only services that accept that audience.

## Tests (`test/auth`, `dune test ./test`)

- `test_auth`: files (each type, malformed ones), where ADC looks
  (Unix, Windows, `CLOUDSDK_CONFIG`), gcloud's project, RFC 3339,
  base64url, and RS256: the JWT signature equals the one `openssl dgst
  -sha256 -sign` made with the same key (`test_key.pem`, a throwaway key
  made with openssl for the test).
- `test_auth_lwt`, `test_auth_eio`: `Auth_scenarios`, once per runner,
  against `Fake_server` (OCaml, `Unix`, an ephemeral port of 127.0.0.1, in
  a domain of its own): Google's hosts are rewritten to it and the clock
  is injected. The two outputs are identical (request targets printed
  percent-decoded: cohttp-eio normalises query strings, curl does not).
  Covered: tokens obtained, cached, renewed in the margin; refresh-token
  rotation; failure while valid (kept, cooldown, then error once
  expired); `invalid_grant`, 503, missing `access_token`, non-JSON,
  missing `expires_in`; 401 → refresh → retry, twice refused, static
  token not retried; 20 concurrent calls cause one refresh (no token,
  expired token, within the margin, all refused once with 401); metadata
  detection (`NO_GCE_CHECK`, DMI without a request, missing
  `Metadata-Flavor`, attempts without hint, with `K_SERVICE`, with
  `GCE_METADATA_DETECT_RETRIES`), token with and
  without scopes, project, email, universe (404), ID token; service
  account grant and self-signed JWTs; impersonation (delegates, lifetime,
  ID token, 403); federation (file and URL sources, JSON format, workforce
  `options`, basic authentication, impersonation, unsupported sources);
  user ID token (present, absent); `external_account_authorized_user`
  (basic authentication, rotation, missing `expires_in`); the default
  chain (each file type, environment overrides, gcloud configuration, the
  well-known file named by `GOOGLE_APPLICATION_CREDENTIALS`, missing and
  malformed files, nothing, metadata server).
  `test_auth_lwt` also checks that cancelling one waiter does not cancel
  the shared refresh.
- Checked by hand: the single-refresh test fails (20 refreshes) with the
  promise sharing removed (Lwt) or the mutex removed (Eio); the
  cancellation test fails without `Lwt.protected`.

## Live (2026-12-01, user credentials)

`checks/auth/live_lwt.exe` and `live_eio.exe` (`Live_scenarios`, one
functor for both runners; identical outputs). User credentials from
`gcloud auth application-default login` (well-known file, quota project
set), project `<test-project>` (Storage, Pub/Sub, Secret
Manager, Service Usage enabled). Requests are written by hand with
`Gcloud_runtime.make`, not the generated bindings. They print statuses,
counts, expiries and project ids, never a token. Read-only.

| Verified live | Result |
|---|---|
| Default chain | well-known file, `authorized_user`, quota project and project id = the project; token in 1 request (expires in 3599 s), cached for the second call |
| Authenticated calls | Pub/Sub `GET v1/projects/P/topics` 200 (0 topics), Storage `GET storage/v1/b?project=P` 200 (0 buckets) |
| `x-goog-user-project` | with it, Cloud Resource Manager (disabled in P) answers `403 PERMISSION_DENIED`, `SERVICE_DISABLED`, `consumer projects/P`; without it, 200 (3 projects visible to the user, count only; presumably charged to gcloud's OAuth client project, which has the API enabled: inferred, not shown). Pub/Sub and Storage answer 200 either way |
| Renewal | clock moved to 100 s before expiry (within the margin): 1 token request, a new token, expiry 3499 s later, accepted by Pub/Sub; then cached again |
| Single refresh | 10 concurrent Pub/Sub calls on a cold cache: 10/10 succeed, 1 token request, 10 API requests |
| 401 for real | first cached token bogus (`ya29.not-a-token`, never sent to the token endpoint): Pub/Sub `401 UNAUTHENTICATED`, `ACCESS_TOKEN_TYPE_UNSUPPORTED`; invalidated, refreshed (provider called twice), retried: 200 |
| Scopes | the login's: `openid email userinfo.email cloud-platform sqlservice.login` (tokeninfo). Refresh grant with `scope=userinfo.email`: accepted; Pub/Sub then `403 PERMISSION_DENIED`, `ACCESS_TOKEN_SCOPE_INSUFFICIENT`, Storage `403 insufficientPermissions`. With `scope=cloud-platform`: accepted, both 200. With `devstorage.read_only` (implied by `cloud-platform`, not granted literally) or `drive.readonly`: `400 invalid_scope` |
| User ID token | `id_token` in the grant's answer (921 bytes, `iss` `https://accounts.google.com`, `aud` = the client id, `email` claim, 1 h) |
| Project id order | as implemented: `GOOGLE_CLOUD_PROJECT` > `GCLOUD_PROJECT` > `CLOUDSDK_CORE_PROJECT` > the active configuration; `CLOUDSDK_ACTIVE_CONFIG_NAME=missing` gives none. `gcloud config get-value project` agrees where it applies (P; `core-x` with `CLOUDSDK_CORE_PROJECT=core-x`; `(unset)` for the missing configuration; it ignores `GOOGLE_CLOUD_PROJECT`, which only ADC reads). `GOOGLE_CLOUD_QUOTA_PROJECT` overrides the file's quota project |
| Under js_of_ocaml and wasm_of_ocaml (node 26, `cloudflare-api-lwt-js`) | `Gcloud_lwt.Auth.default` read the well-known file, got a token through `fetch`, and a Pub/Sub call returned 200 (throwaway program, removed) |

Ready, not run (they need IAM changes and a key, the user's call; each
section prints "skipped" without its variable; the commands below were
not run either):

- Impersonation, `GCLOUD_CHECK_IMPERSONATE=EMAIL`: `generateAccessToken`
  (lifetime 600 s) then Pub/Sub, without `x-goog-user-project` (the
  account would need `serviceusage.services.use` on the project named); `generateIdToken` (claims checked); an
  `impersonated_service_account` file built in memory from the user
  credentials.
- Service-account key, `GCLOUD_CHECK_SA_KEY=FILE`: the JWT grant through
  the default chain, Pub/Sub; self-signed JWTs (audience, scope).

Setup (as the user, project owner):

```sh
P=<test-project>
SA=gcloud-ocaml-check@$P.iam.gserviceaccount.com
KEY=~/tmp/gcloud-scratch/sa-key.json
gcloud services enable iamcredentials.googleapis.com --project=$P
gcloud iam service-accounts create gcloud-ocaml-check --project=$P
gcloud projects add-iam-policy-binding $P \
  --member=serviceAccount:$SA --role=roles/pubsub.viewer --condition=None
gcloud iam service-accounts add-iam-policy-binding $SA --project=$P \
  --member=user:$(gcloud config get-value account) \
  --role=roles/iam.serviceAccountTokenCreator
gcloud iam service-accounts keys create $KEY --iam-account=$SA  # key check only
```

Run (role bindings can take a few minutes to apply):

```sh
GCLOUD_CHECK_IMPERSONATE=$SA GCLOUD_CHECK_SA_KEY=$KEY \
  ./_build_auth/default/checks/auth/live_lwt.exe
```

Teardown:

```sh
gcloud iam service-accounts keys delete \
  $(python3 -c "import json,sys;print(json.load(open(sys.argv[1]))['private_key_id'])" $KEY) \
  --iam-account=$SA --quiet
rm -f $KEY
gcloud projects remove-iam-policy-binding $P \
  --member=serviceAccount:$SA --role=roles/pubsub.viewer --condition=None
gcloud iam service-accounts delete $SA --project=$P --quiet
gcloud services disable iamcredentials.googleapis.com --project=$P
```

(Key creation fails if the organisation policy
`iam.disableServiceAccountKeyCreation` applies.)

Fakes only: the metadata server (detection, tokens, ID tokens); IAM
Credentials; STS and `external_account` (no pool);
`external_account_authorized_user` (no workforce pool); service-account
keys; other universes.

## Live, before credentials (2026-12-01)

- `checks/auth`: "no credentials" (no file, no metadata server), after
  about 10 s of detection (1 s since the change above).
- Deliberately invalid inputs, to see Google parse our requests (not to
  be repeated: no made-up credentials to Google's endpoints):
  - an `authorized_user` file with a made-up client id:
    `oauth2.googleapis.com/token` answers `401 invalid_client: The OAuth
    client was not found.`;
  - a `service_account` file with the test key and a non-existent
    account: `400 invalid_grant: Invalid grant: account not found` (the
    JWT was parsed);
  - an `external_account` file with a non-existent pool:
    `sts.googleapis.com/v1/token` answers `400 invalid_target`.

## js_of_ocaml (2026-12-01)

js_of_ocaml 6.5.0+41 and wasm_of_ocaml are in the switch. A program
linking `gcloud.runtime`, `gcloud.auth`, `gcloud.lwt` and
`cloudflare-api-lwt-js` builds in `js` and `wasm` modes, and runs under
node (above; with the runners as at commit 7d1e01d): `unix` is only used for `Unix.gettimeofday`, which both
runtimes provide; files and the environment go through their node
support. In a browser or a Worker, `Sys.getenv` and files are absent, so
`default` should end at the metadata probe (a failing `fetch`) and answer
`No_credentials` (not tried): pass credentials explicitly (`static`,
`credentials`).
Nothing blocks; a clock injected by the runner would only drop the
`unix` dependency. `gcloud.auth-service-account` builds but fails at run
time: zarith (`ml_z_*`), mirage-crypto (`mc_*`), digestif and
`mirage-crypto-rng.unix` have no JavaScript primitives here. Keys there
need Web Crypto (PLAN 6.8).

## Packaging (proposal, 2026-12-01)

The `gcloud` package depends on `mirage-crypto-pk`, `mirage-crypto-rng`,
`x509`, `lwt` and `eio` because every library is in it. Proposed, as
Cloudflare's `cloudflare-api-{lwt,eio,async}`: `gcloud` (runtime, auth:
`jsont`, `cloudflare-api`), `gcloud-lwt`, `gcloud-eio`, `gcloud-async`,
and `gcloud-auth-service-account` (the three crypto packages). Each needs
its `public_name` renamed with it (e.g. `gcloud.auth-service-account` →
`gcloud-auth-service-account`), and the tests that link the signer
(`test/auth`, `(package gcloud)`) move to that package. `x509` stays a
dependency of `gcloud-eio` (`Gcloud_eio.conn` takes an
`X509.Authenticator.t`; TLS through `cloudflare-api-eio`). `dune-project`
is shared: not changed.

Done (2026-12-02), with `gcloud-api` and `gcloud-gen` beside them and the
tests moved to the package they exercise: README, "Packages".

## Sources (fetched 2026-12-01)

- google-auth-library-python, `main`
  (`https://raw.githubusercontent.com/googleapis/google-auth-library-python/main/`):
  `google/auth/_default.py`, `_cloud_sdk.py`, `environment_vars.py`,
  `_helpers.py` (`REFRESH_THRESHOLD`), `credentials.py` (`token_state`,
  `apply`), `jwt.py`, `iam.py`, `impersonated_credentials.py`,
  `external_account.py`, `identity_pool.py`, `aws.py`, `pluggable.py`,
  `compute_engine/_metadata.py`, `compute_engine/credentials.py`,
  `oauth2/_client.py`, `oauth2/credentials.py`,
  `oauth2/service_account.py`, `oauth2/sts.py`, `oauth2/utils.py`.
- google-cloud-go, `main`: `auth/auth.go`, `auth/credentials/detect.go`,
  `auth/credentials/filetypes.go`, `auth/internal/credsfile/filetype.go`,
  `auth/credentials/internal/externalaccount/externalaccount.go`,
  `compute/metadata/metadata.go`; golang.org/x/oauth2 `token.go`.
- Fetched later the same day: google-auth-library-python
  `external_account_authorized_user.py`, `_exponential_backoff.py`,
  `impersonated_credentials.py`; google-cloud-go
  `auth/credentials/internal/externalaccountuser/externalaccountuser.go`,
  `compute/metadata/syscheck_linux.go`.
- AIP-4110 to 4118 (`aip-dev/google.aip.dev`, `aip/auth/41xx.md`).
- Docs: IAM Credentials `generateAccessToken` and `generateIdToken`, STS
  `v1/token`, Compute "verifying instance identity" and "authenticate
  workloads", "OAuth 2.0 for server to server applications".

Verified there (corrections to the plan's list from memory): the
`token_uri` of `authorized_user` files is ignored; `quota_project_id` is
not read from keys; the grant JWT's `aud` is the constant token URL;
detection pings `169.254.169.254`, not `metadata.google.internal`;
`NO_GCE_CHECK` must be `true`; retryable statuses include 504; STS
`options` is encoded twice; `expires_in` is required from STS; user
credentials are refused outside `googleapis.com`. Only gap: the STS REST
page does not show the `userProject` key of `options` (it is in Python's
source).

## Not done

- Executable and AWS subject-token sources (designed: `File.subject_source`
  parses them; providers fail with `Unsupported`). AWS needs SigV4 (smaws
  has it; not a dependency). Executables need
  `GOOGLE_EXTERNAL_ACCOUNT_ALLOW_EXECUTABLES=1` and a process API per
  runner.
- `gdch_service_account`: refused as an unsupported type. ID tokens
  from service-account keys (the `target_audience` grant): not done.
- Impersonation files with `external_account` source credentials:
  refused, as by Python (which accepts `authorized_user`,
  `service_account` and `external_account_authorized_user`, as we do).
- Python also retries on OAuth error codes (`internal_failure`,
  `server_error`, `temporarily_unavailable`) whatever the status: not
  done (the status decides).
- Background refresh (stale-while-revalidate): not done.
- mTLS to the metadata server, regional STS, trust boundaries: not done.
- Web Crypto signing for the JavaScript backends (PLAN 6.8).
- `Gcloud_async` compiles; no test runs it.

## Impersonation, live (2026-12-02)

Run with `GCLOUD_CHECK_IMPERSONATE` on a temporary service account (setup and teardown as
above), Lwt and Eio, same results:
- `generateAccessToken` with lifetime 600 s: a token expiring in 599 s; Pub/Sub topics with it:
  200.
- `generateIdToken`: `aud` is the audience asked for, `email` is the account.
- An in-memory `impersonated_service_account` file over the user credentials: 200.
- The Token Creator binding took a few minutes to apply: the first runs got 403
  `PERMISSION_DENIED` from `iamcredentials`, decoded as such.

Service-account keys were first tested against fakes only: the project's organisation forbids
key creation (`constraints/iam.disableServiceAccountKeyCreation`). The account, its bindings and
the IAM Credentials API were removed afterwards.

On 2026-12-04, with the constraint lifted on the test project for the time of the check
(`GCLOUD_CHECK_SA_KEY`, Lwt and Eio): the JWT grant gives a token (3599 s), Pub/Sub answers 200
with it and with self-signed JWTs (audience, scope); one token request. Impersonation was run
again the same day (both runners, as above). The key, the account and its bindings were deleted.

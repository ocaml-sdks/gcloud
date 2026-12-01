# Phase 2: authentication (2026-12-01)

Application default credentials (ADC), written once over the runners' I/O
(PLAN §2, Phase 2). Nothing was checked with real credentials: there are
none on this machine. What was checked live is listed under "Live".

## Result

| Step | State |
|---|---|
| 1. User credentials (`authorized_user`) | done |
| 2. Metadata server (token, project id, email, ID token, universe, detection) | done |
| 3. Service-account keys (JWT grant, self-signed JWT) | done, in `gcloud.auth-service-account` |
| 4. Default chain, project id, quota project | done |
| 5. Impersonation (`generateAccessToken`, `generateIdToken`, the file type) | done |
| 6. Workload identity federation | file and URL sources, STS, impersonation; executable and AWS sources parsed, fail with `Unsupported` |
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
  libraries pass `cloud-platform`.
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
  `project_id`; for gcloud's file, the active gcloud configuration's
  `[core] project` (read from `$CLOUDSDK_CONFIG/configurations/`, where
  Python runs `gcloud config get project`); for the metadata server,
  `project/project-id`. Not for `external_account` (Python asks Cloud
  Resource Manager): none.
- **Quota project**: the `~quota_project` argument, then
  `GOOGLE_CLOUD_QUOTA_PROJECT`, then the file's `quota_project_id` (not
  read from service-account keys, as in Python).
- **Universe domain**: recorded (`universe_domain`), used for IAM and STS
  host names; user credentials outside `googleapis.com` fail
  (`Unsupported`), as in Python. The metadata server's universe is
  readable (`Metadata.universe_domain`) but not fetched by `default`.
- **Metadata detection** (Python's `is_on_gce`): `NO_GCE_CHECK=true`
  disables it; `GET http://GCE_METADATA_IP` (default `169.254.169.254`)
  must answer 200 with `Metadata-Flavor: Google`, within
  `GCE_METADATA_TIMEOUT` (3 s), in `GCE_METADATA_DETECT_RETRIES` (3)
  attempts; else, on Linux, a DMI product name starting with `Google`.
  Off Google Cloud, where the address does not answer, this takes about
  10 s (measured with `checks/auth`); Go races a DNS lookup of
  `metadata.google.internal` instead. Metadata reads go to
  `GCE_METADATA_HOST`, `GCE_METADATA_ROOT`, else
  `metadata.google.internal`, and their answers must carry
  `Metadata-Flavor: Google` too.
- **Clock**: `Unix.gettimeofday` by default (the runners now link `unix`;
  for `Gcloud_lwt` under js_of_ocaml this relies on its `unix` stubs, not
  tried); tests inject one.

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
  expired token, within the margin, all refused once with 401); metadata detection
  (`NO_GCE_CHECK`, DMI, missing `Metadata-Flavor`), token with and
  without scopes, project, email, universe (404), ID token; service
  account grant and self-signed JWTs; impersonation (delegates, lifetime,
  ID token, 403); federation (file and URL sources, JSON format, workforce
  `options`, basic authentication, impersonation, unsupported sources);
  the default chain (each file type, environment overrides, gcloud
  configuration, missing and malformed files, nothing, metadata server).
  `test_auth_lwt` also checks that cancelling one waiter does not cancel
  the shared refresh.
- Checked by hand: the single-refresh test fails (20 refreshes) with the
  promise sharing removed (Lwt) or the mutex removed (Eio); the
  cancellation test fails without `Lwt.protected`.

## Live (2026-12-01, no credentials)

- `checks/auth`: "no credentials" (no file, no metadata server), after
  about 10 s of detection.
- Deliberately invalid inputs, to see Google parse our requests:
  - an `authorized_user` file with a made-up client id:
    `oauth2.googleapis.com/token` answers `401 invalid_client: The OAuth
    client was not found.`;
  - a `service_account` file with the test key and a non-existent
    account: `400 invalid_grant: Invalid grant: account not found` (the
    JWT was parsed);
  - an `external_account` file with a non-existent pool:
    `sts.googleapis.com/v1/token` answers `400 invalid_target`.
- Not checked live: a token obtained from any source; the metadata
  server; IAM Credentials; a 401 on an API call; quota project headers
  accepted.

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
- `external_account_authorized_user`, `gdch_service_account`: refused as
  unsupported types. ID tokens from service-account keys (the
  `target_audience` grant) and from user credentials: not done.
- Python also retries on OAuth error codes (`internal_failure`,
  `server_error`, `temporarily_unavailable`) whatever the status: not
  done (the status decides).
- Background refresh (stale-while-revalidate): not done.
- mTLS to the metadata server, regional STS, trust boundaries: not done.
- Web Crypto signing for the JavaScript backends (PLAN 6.8).
- `Gcloud_async` compiles; no test runs it.

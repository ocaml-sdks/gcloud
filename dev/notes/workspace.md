# Workspace APIs: user consent, delegation, Gmail, Sheets, Drive

Branch `workspace` (2026-12-04). Gmail, Sheets and Drive made usable:
the consent flow of installed applications, domain-wide delegation,
three API packages, their bindings checked against a fake server,
examples, a live check (built, not run), the guide's section "User
credentials and Workspace APIs" (`doc/authentication.md`), and a design
for batch requests (not implemented). Nothing here was run against
Google: no consent, no token request, no API call. The only network
access was unauthenticated: Discovery documents (`gen/update-spec.sh`)
and documentation pages.

## Decisions

**Names (decided 2026-12-04).** Same project, same names: the Workspace
APIs are `gcloud-api-gmail`, `gcloud-api-sheets`, `gcloud-api-drive`, as
the Cloud ones (PLAN 6.3, `dev/RELEASE.md`).

**Where the consent flow lives.**

- `Gcloud_auth.Consent` (in `gcloud.auth`, pure, no I/O, js-safe): the
  client file, the session (`state`, PKCE verifier, authorization URL),
  and what to answer each request that reaches the listener
  (`Consent.handle`: a decision and a fixed page). The code exchange is
  `Auth.exchange_code` over the runner's `http` (the same `post_form` and
  token parsing as the other grants), and `Auth.of_grant` makes
  credentials that use the first access token, then the `authorized_user`
  refresh, through the same cache and renewal as every provider.
- `gcloud-auth-consent` (new package, native, OCaml 4.14): the loopback
  listener (Unix sockets, blocking, `select`), the system's randomness,
  the 0600 file writer, `open_browser`. A runner calls it in a thread
  (`Lwt_preemptive.detach`, `Eio_unix.run_in_systhread`,
  `Async.In_thread.run`: all three compiled in `doc/examples`).
- Rejected: a listener per runner (three copies of the code that faces
  the browser; `gcloud-lwt` must stay linkable with js_of_ocaml, so Lwt's
  would need a sublibrary with `lwt.unix`; Async's would add
  `async_unix` to `gcloud-async`'s needs). One blocking listener in a
  thread serves one browser redirect: no concurrency is needed.

**Randomness.** `Openapi_runtime.rng` is `Random.State` (not a CSPRNG)
and is left as it is. The state and the verifier take a `~random:(int ->
string)` that must give exactly the bytes asked for
(`Invalid_argument` otherwise, and if the state and the verifier come out
equal). `Gcloud_auth_consent.random` is
`Mirage_crypto_rng_unix.getrandom` (`getrandom(2)`, `getentropy(3)`,
`BCryptGenRandom`), the source `gcloud-auth-service-account` already
depends on (mirage-crypto-rng >= 1.2.0). Rejected: reading
`/dev/urandom` (not portable).

**SHA-256** for the S256 challenge: the Storage layer's pure
implementation (used for signed URLs) moved to `Gcloud_auth.sha256`; the
layer uses it from there. Rejected: digestif (C stubs: no js).

**Endpoints.** The authorization endpoint
(`https://accounts.google.com/o/oauth2/v2/auth`) and the token endpoint
(`oauth2_token_url`) are always Google's. The client file's `auth_uri`
and `token_uri` are validated, never used: a file naming others is
refused (`Invalid_credentials`, the URL with its query redacted) unless
`~trust_urls:true`, and even then they are not used. The brief asked for
"Google's fixed one unless the client file's universe says otherwise":
a universe other than `googleapis.com` is refused as for credential
files (mismatch: `Invalid_credentials`; another universe expected:
`Unsupported`), because user credentials in other universes are not
supported by this library (`authorized_user` is refused there too).
`web` clients are `Unsupported` (their redirect URIs are registered,
not loopback).

**The redirect.** Exactly `GET /` with `Host: 127.0.0.1:PORT` (a page
reaching the port through DNS rebinding sends another Host). Other paths
(`/favicon.ico`), hosts and methods get a fixed page and are ignored. A
request to `/` with `Host` right but a missing, repeated or wrong `state`
ends the flow with `Invalid_credentials`: a local program can thus abort
a flow it could not complete (it could not do more: it lacks the state).
Rejected: ignoring such requests, which would let a local page keep the
listener busy until the timeout; ending is simpler to explain. `error=`
gives `Refused` with the authorization endpoint, status 302, the error
(cut at 64 characters) and its description (at 200) reduced to printable
ASCII. `access_type=offline` is always sent (Google's pages
disagree on whether installed applications get a refresh token without
it; google-auth-oauthlib sends it); a response without `refresh_token`
is an error.

**`open_browser`** runs `xdg-open` (or `open`) with the URL as its only
argument (no shell; only URLs starting with the authorization endpoint
and without control characters or spaces), and waits 2 s at most: when
`xdg-open` runs the browser in the foreground, `authorize` must go on to
listen. It is never called by the library: `~show` decides.

**The file.** `save` writes a new file in the same directory
(`O_CREAT|O_EXCL|O_CLOEXEC`, mode 0600, `fchmod` 0600 against the umask,
`fsync`), then renames it over the path: an existing file of another
mode is replaced, a symbolic link is replaced rather than followed.
Errors name the path, never the contents.

**Domain-wide delegation (`?subject`).** As google-auth (Python):
with a key, the JWT's `sub` (`service_account`, `of_file`, `default`);
keyless, `impersonated ~subject` calls IAM Credentials `signJwt` with
the claims (`iss` the service account, `scope`, `aud` the token URL,
`iat`, `exp` one hour later, `sub`), then the jwt-bearer grant at
`oauth2.googleapis.com/token`; an `impersonated_service_account` file
with `~subject` does the same. Go's library uses the legacy
`assertion` grant for the second step; Python's jwt-bearer was followed.
Not implemented, and why:

- the metadata server's credentials with `~subject`: `Unsupported` (it
  cannot sign a JWT with a `sub`; Python's `compute_engine.Credentials`
  has no subject either), with the recipe in the message (impersonate
  the attached service account with `~subject`);
- `self_signed_jwt` with a subject: Google's self-signed JWTs (audience
  or scopes) do not carry a delegated user;
- user credentials and federation (`authorized_user`,
  `external_account`, `external_account_authorized_user`) with
  `~subject`: `Unsupported` (no service account to delegate);
- delegation outside `googleapis.com`: `Unsupported`.

**`Gcloud_runtime.with_fields` and `Page.with_fields`.** Drive's
`files.list` answers few members unless `fields` asks, and a mask
without `nextPageToken` silently stops a list after its first page. The
page variant (typed for paginated operations) adds `nextPageToken` at
the mask's top level unless it is there (or `*`).

**Bytes in base64url.** Discovery says `format: byte` for Gmail's `raw`
and `data`, which Gmail wants URL-safe. The front end
(`gen/src/discovery.ml`) gives a byte member whose description says
base64url or URL-safe the format `google-base64url`, which the profile
maps to `Gcloud_runtime.base64url` (written URL-safe, padded; read in
either alphabet). 10 of the 523 documents have such members.

## Security points and their tests

| Point | Test |
|---|---|
| `state` required, compared in constant time, wrong/missing/repeated refused | `test/consent` ("requests to the listener": no state, another state, the state cut short, twice; an error with another state or none). Constant time is by construction (`constant_time_equal`, a full pass over equal-length strings), not measured. |
| PKCE verifier: 43 characters of `[A-Za-z0-9_-]` from 32 CSPRNG bytes; challenge S256 | `test/consent` (RFC 7636 appendix B vector; length and alphabet; a short random refused; two `random` calls differ; FIPS 180-4 SHA-256 vectors including 1,000,000 bytes) |
| Listener: loopback only, one redirect, fixed page, other paths ignored, timeouts | `test/consent` ("the listener": an idle preconnect, `/favicon.ico`, another Host, a 9000-byte head answered 431, the redirect; the idle connection closed; a 0.3 s deadline; an idle-only connection closed by the read timeout; `max_requests`; "authorize": the port closed afterwards, also when `show` raises). Binding to 127.0.0.1 and refusing non-loopback peers are by construction (no non-loopback peer in a test). |
| `error=` redirect: a clear error | `test/consent` (access_denied; an error description with CR, LF, ESC and HTML reduced to printable ASCII); `test/consent` "error redirect" through the listener |
| Code, tokens, client secret, verifier never in logs, errors or printers | `test/consent` (every error message and page checked for the secret, the code and the refresh token); `test/auth` (exchange failures: no refresh token, `invalid_grant`, checked for the code and secret; `describe`); `test/io/test_logs_{lwt,cohttp,eio,async}` (Logs at Debug and the runner's log events during an exchange, a call and a refresh: the code, verifier, client secret, refresh token and both access tokens in no message; 6 log events each). No printer exists for `code`, `session` or `grant`. Over plain HTTP to the fake: with Eio over TLS, the `tls` library's `tls.tracing` hex-dumps the token request at `Debug` (doc/authentication.md, "Tokens in logs"), the code and secret included. |
| Token endpoint fixed; client file untrusted (`?trust_urls`) | `test/consent` ("client files": foreign `token_uri` and `auth_uri` refused, the query redacted; an `http` URL; `~trust_urls`; web clients; universes) |
| File mode 0600, links not followed | `test/consent` ("the credential file": over a 0644 file, over a symbolic link, a missing directory; round trip) |
| No silent browser | `test/consent` ("open_browser" with a fake `xdg-open` on `PATH`: the URL its only argument; non-Google URLs, `file:` and URLs with spaces refused); the library never calls it |
| Delegation: `sub` where expected, refusals | `test/auth` ("domain-wide delegation": with a key, keyless with `signJwt`, denied, another universe, `of_file`; "~subject through the chain": key file, impersonated file, user and metadata refused without a request) |

## The bindings (item 4): findings

Checked against a fake server (`test/workspace`) with Lwt: Gmail
`messages.list` (a query, two pages), `get` (metadata headers repeated
in the query; `raw` and `data` decoded from base64url), `send` with `raw`
(JSON, URL-safe) and as `message/rfc822` media (simple, and multipart
with metadata); Sheets `values.get`, `update`, `append` (a range with a
quote, a space and `!`, percent-encoded in the path) and a `batchUpdate`
of two requests; Drive `files.list` (`q`, `fields`, two pages, a page
token with `/` and `+`), `get_media`, `export_media`, a multipart
`create_media`. All requests were as Google documents them.

Fixed here:

- Gmail's `raw` and `MessagePartBody.data` were sent in the standard
  base64 alphabet (Discovery says only `byte`): base64url now (front
  end and profile, test first in `gen/test`).
- `fields`: `Gcloud_runtime.with_fields`, `Page.with_fields` (test
  first in `test/test_runtime`).
- `Gcloud_auth_consent`: a request head of more than 8 KiB arriving
  whole in the buffer was answered as a request (400) instead of 431
  (found by `test/consent`, fixed before the commit).

For upstream (openapi-gen) or the front end, not done:

- Gmail's `userId` is a required `~user_id` although Discovery gives it
  `default: me` (every Gmail method). Proposal: path parameters with a
  Discovery default become optional arguments (`?user_id`, default
  `"me"`). Needs openapi-gen's operation emitter to accept an optional
  path parameter with a default (today path parameters are required):
  spec for upstream — `parameters[].x-default` (or `schema.default`) on
  a path parameter makes it `?name` with that default, substituted when
  absent; the front end would then pass Discovery's `default`.
- Drive's `files.export` exists twice: `export` (JSON, returning `unit`:
  Discovery gives no response, and the body is the exported file) and
  `export_media` (the download). The first is useless. Proposal (front
  end, `gen/src/discovery.ml`): for a method with
  `supportsMediaDownload` and no response schema, emit only the media
  variant. Left: it changes the generated interface of other APIs too;
  to measure over the 523 documents first.
- Sheets' `Request` is a record of 74 optional members of which exactly
  one must be set ("A single kind of update"); nothing checks it. No
  proto exists for Sheets (nor Gmail, Drive), so the oneof annotations
  cannot be derived. Proposal: a hand-written `oneofs` entry in
  `gen/annotations/sheets.v4.json` (the annotation format supports it)
  turning `Request` and `Response` into unions. Left: a public type
  change to decide.
- Drive's `files.download` returns a long-running operation that cannot
  be polled (Drive has no `operations.get` of the standard form; the
  generator says so). Left.
- The generator's pagination report for Drive: 12 paginated methods, 11
  resolved; the twelfth, `changes.watch`, takes a `pageToken` but
  returns a `Channel`, rightly not paginated.

Left, painful but correct:

- Sheets' cells are `Jsont.json` (Discovery: `any`): `Jsont.Json.string`,
  `number`, `bool` to write, a match to read.
- `Gcloud_lwt.Media.upload` defaults to `application/octet-stream`
  while Gmail's media methods accept `message/*` only: the caller must
  pass `~content_type:"message/rfc822"`. Proposal: refuse locally a
  content type outside the method's `accept` list (it is in the upload
  value). Not done.
- Enumerations follow the API's values: Gmail's `format` is `Minimal |
  Full | Raw | Metadata`, Sheets' options `USER_ENTERED`, `RAW`.

## Sizes (item 3)

Generated code (`api/**/*.ml{,i}`): 444,926 lines on `main`, 488,555 on
this branch (gmail 7,479; sheets 23,564; drive 12,586), under the budget
of about 500,000. Clone (`git clone --no-local --bare --single-branch`,
the pack): 10,295,663 bytes on `main`, 10,793,566 here (+0.5 MB). The
budget "under about 10 MB" was already exceeded on `main` (by 0.3 MB in
decimal units; 9.8 MiB); this adds 0.5 MB. Proposal: raise the clone
budget to 12 MB, or stop committing `gen/spec/*.json` for APIs whose
`api/` is committed (the documents are 0.9 MB here, fetched again by
`gen/update-spec.sh`); not decided here. Installed size, estimated as in
`dev/RELEASE.md` (0.45 kB a line plus 0.3 MB; not built for this): gmail
3.7 MB, sheets 10.9 MB, drive 6.0 MB.

## Batch requests (item 5): design, not implemented

What Google documents (Gmail, Drive, Calendar, Cloud Storage pages,
2026-12-04; the research notes are not committed): a `POST` of
`multipart/mixed` to the API's own endpoint (`rootUrl + batchPath`:
`https://gmail.googleapis.com/batch`, `https://sheets.googleapis.com/batch`,
`https://www.googleapis.com/batch/drive/v3`; the global endpoint was
turned down in 2020), each part `Content-Type: application/http` with an
optional `Content-ID`, its body a request with a path-only request line;
outer headers (Authorization) apply to every part; the response is
`multipart/mixed`, parts in request order, `Content-ID: response-<id>`;
at most 100 calls (Gmail recommends 50), one API per batch, no media
(Drive: no export), a batch counts as n requests for quota. Python's
client implements it (Content-ID matching, one second batch for parts
answered 401, no retry of other parts); Go's and Node's do not.

Design:

- `Gcloud_runtime.Batch` (pure, js-safe): `type t`; `add : t -> 'a op ->
  (('a, error) result -> unit) -> unit` (a continuation per part: no
  GADT in the interface); `request : t -> raw request` (serialisation:
  the op's method, path and query relative to its root, its headers, its
  JSON body; `Content-ID: <BASE+N>`); `handle : t -> raw response ->
  unit` (parse the multipart, match parts by Content-ID, else by
  position; decode each part with the op's own response decoder and
  Google's error decoding). Refused at `add`: media uploads and
  downloads, ops of another root URL than the first, more than 100.
- `batchPath` from Discovery: the front end puts it in each API's
  `Api_endpoints` (`batch_url`), so that a batch follows `~location`,
  universes and a client's `~base_url` as other requests do.
- Runners: `Gcloud_lwt.batch : Client.t -> Batch.t -> unit Lwt.t` (and
  Eio, Async): one POST with the client's credentials; parts answered 401
  are sent again once in a second batch after a token renewal (as
  Python); parts answered 429/5xx are sent again in a later batch, with
  the client's backoff, only for idempotent methods; the outer request
  is retried only if every part is idempotent.
- Not: heterogeneous batches (turned down), pages (`all` over a batch),
  long-running operations.

Estimate: runtime serialiser and parser with tests against fixtures,
2 days; the front end's `batch_url` and regenerated `api/`, half a day;
runner glue and fake-server tests with the three runners, 1 day; docs and
a live check (Gmail `messages.get` for a page of ids, Drive metadata),
half a day: about 4 days, with the wire details below to verify live
first. Unverified: whether `gmail.googleapis.com/batch/gmail/v1` works as
well as `/batch`; whether absolute URLs in parts are refused; LF-only
line endings; whether 429 comes per part or for the whole batch. Worth
it for Gmail (`messages.get` per id after a list); HTTP/2 concurrency
gives most of the gain where the runner has it.

## Assumptions, not tested live

Nothing in this branch ran against Google. In particular, unverified:

- the consent flow with a real browser and Google's consent screen; that
  Google accepts `http://127.0.0.1:PORT/` for a Desktop app client without
  registration (documented); that a token response for an installed app
  with `access_type=offline` has a `refresh_token` (documented);
- the token exchange's error bodies (modelled on the refresh grant's);
- the live shape of Gmail, Sheets and Drive responses (from Discovery and
  the reference pages);
- that a spreadsheet created through Sheets is visible to `drive.file`
  (the live check deletes it through Drive; documented: files created by
  the app);
- domain-wide delegation (needs a Workspace domain and an
  administrator): neither with a key nor with `signJwt`.

The guide's console steps and limits (the menu "Google Auth platform"
with Branding, Audience, Clients; 100 test users; test users'
authorizations expiring after seven days; refresh tokens unused for six
months; the secret shown only at creation; the scope categories) are
from Google's public pages read on 2026-12-04, not from using the
console.

## A later live check (the owner's steps)

1. In a project of yours, enable the Gmail, Google Drive and Google
   Sheets APIs.
2. Google Auth Platform: configure the consent screen (audience
   External, status Testing) and add your account as a test user.
3. Clients, Create client, type Desktop app; download its JSON file
   outside the repository (e.g. `~/tmp/gcloud-scratch/client.json`).
4. `dune build checks/workspace/live_lwt.exe`, then:

   ```sh
   GCLOUD_CHECK_WORKSPACE_CLIENT=~/tmp/gcloud-scratch/client.json \
   GCLOUD_CHECK_WORKSPACE_CREDENTIALS=~/tmp/gcloud-scratch/workspace-user.json \
   GCLOUD_CHECK_WORKSPACE_WRITE=1 \
   ./_build/default/checks/workspace/live_lwt.exe
   ```

   Open the printed URL in a browser on the same machine, choose the test
   account, accept the "unverified app" warning and the three scopes
   (`gmail.readonly`, `drive.file`, `spreadsheets`). Without
   `GCLOUD_CHECK_WORKSPACE_WRITE=1` only Gmail is read (counts and one
   message id). Expect "all passed", and no `gcloud-ocaml-check-*` file
   left in Drive.
5. Afterwards: revoke the grant (myaccount.google.com/permissions),
   delete `workspace-user.json`, and delete the OAuth client if it is no
   longer needed.

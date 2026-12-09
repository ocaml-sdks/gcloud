# Workspace APIs: user consent, delegation, Gmail, Sheets, Drive

Branch `workspace` (2026-12-04). Gmail, Sheets and Drive made usable:
the consent flow of installed applications, domain-wide delegation,
three API packages, their bindings checked against a fake server,
examples, a live check (built, not run), the guide's section "User
credentials and Workspace APIs" (`doc/authentication.md`), and a design
for batch requests (not implemented). The branch's own work ran nothing against Google (the only network
access was unauthenticated: Discovery documents and documentation
pages); the owner then ran the live check, twice (below).

Since 2026-12-05 (the packaging decision, `dev/RELEASE.md` decision 3),
Gmail, Sheets and Drive are no longer packages: users generate the
methods they call; this repository's tests and checks use private
subsets (`test/apis/gmail`, `sheets`, `drive`: `gcloud_gmail_v1`, ...,
`gen/subsets`), and the three examples became one project generating its
own, `examples/workspace`. `gcloud-auth-consent` stays a package.

## Live check (2026-12-04)

`checks/workspace/live_lwt.exe` (built at 5ca9295, before the path
parameter defaults: `~user_id:"me"` given), run by the owner with a
Desktop app client of the test project (consent screen External, in
Testing, the owner as test user), `GCLOUD_CHECK_WORKSPACE_WRITE=1`: all
passed. The consent flow against Google (the URL opened in a browser on
the same machine, the redirect to the loopback listener, the code
exchanged, the three scopes granted, the file saved with mode 600); Gmail
`users.getProfile`, `messages.list` and `get`; Sheets `create`,
`batchUpdate`, `values.update`, `append`, `get`; Drive `files.export`
(CSV, numbers in the account's locale: `"1,5"`), a multipart `create`,
`list` with `q`, `fields` and pages of 1, `get` with `alt=media` (1020
bytes, equal), `delete`. The check's two files were deleted, the saved
credentials too. Not run live: domain-wide delegation (needs a Workspace
domain and its administrator), the Eio and Async examples, a refresh
after the first token's expiry.

Run again by the owner on 2026-12-08 (main at 0898d3e, the bindings now
the private subsets `test/apis/gmail`, `sheets`, `drive`; a new consent,
`GCLOUD_CHECK_WORKSPACE_WRITE=1`): all passed, the same 15 lines (the
three scopes granted, the file saved with mode 600, Gmail's profile and
a message, the spreadsheet created, renamed, written and read, the CSV
export, the multipart create, the list, the download of 1020 bytes
equal, both files deleted).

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
  listener (Unix sockets, blocking, in a thread of its own: "The
  listener's loop" below), the system's randomness, the 0600 file
  writer, `open_browser`. A runner calls it in a thread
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
(`/favicon.ico`), hosts and methods get a fixed page and are ignored, and
so is a `GET /` with none of `state`, `code` and `error` (review 3, 4:
what a web page's `<img src="http://127.0.0.1:PORT/">` sends, the right
`Host` included). A request to `/` with `Host` right, a `code` or an
`error`, and a missing, repeated or wrong `state` ends the flow with
`Invalid_credentials`: a local program, or a web page that guesses the
port, can thus abort a flow. Rejected: ignoring such requests, which
would let them keep the listener busy until the timeout (or until
`max_requests`); ending is simpler to explain.

**Who consented (review 3, 3).** Aborting is not all another local user
can do. The authorization URL (with the `state` and the PKCE challenge)
is in `xdg-open`'s and the browser's command lines (`/proc/PID/cmdline`,
readable by every user by default) and wherever `~show` prints it. A
user who reads it can open it, consent with an account of their own, and
Google redirects their browser to `127.0.0.1:PORT`, this machine's
loopback, with the right `state`: the exchange succeeds and the program
saves their refresh token as its user's. Inherent to loopback flows;
PKCE does not help (the code belongs to the session). What such an
observer cannot do: obtain the user's own code or tokens. Mitigation,
without new dependencies: the grant's `identity`, the claims of the
token response's `id_token` (Google returns one when the scopes include
`openid`, `email` or `profile`: native-app page, step 5's table; `email`
and `email_verified` with the `email` scope: OpenID Connect page), and
`Consent.check_login_hint` (the `sub`, or the verified `email` without
case, against `~login_hint`; failing closed: no hint, no ID token, no
e-mail, an e-mail not verified). The signature is not checked: the ID
token is received directly from Google's token endpoint over TLS
(OpenID Connect Core 1.0, 3.1.3.7, item 6: "the TLS server validation
MAY be used to validate the issuer in place of checking the token
signature"; Google's OpenID Connect page says the same for this case),
which is sound as long as the runner verifies the server's certificate
(all three do); issuer, audience (the client id) and expiry are checked
(items 2, 3, 9). An ID token failing them, or not decodable, gives no
identity rather than failing the exchange (which would lose a valid
refresh token). Rejected: verifying the signature (Google's JWKS, a
fetch and RS256 verification: a dependency for no gain here); checking
automatically whenever a hint is given (callers who use the hint only as
a hint, without `openid email`, would fail). `error=`
gives `Refused` with the authorization endpoint, status 302, the error
(cut at 64 characters) and its description (at 200) reduced to printable
ASCII. `access_type=offline` is always sent (Google's pages
disagree on whether installed applications get a refresh token without
it; google-auth-oauthlib sends it); a response without `refresh_token`
is an error.

**`open_browser`** runs `xdg-open` (or `open`), the first of `PATH` that
is a regular file this process may execute (review 3, 8), with the URL
as its only argument (no shell; only URLs starting with the
authorization endpoint and without control characters or spaces), and
waits 2 s at most: when `xdg-open` runs the browser in the foreground,
`authorize` must go on to listen; a thread then waits for the command,
so that it is reaped when it exits (no zombie). Rejected: a double fork
(the exit status, which reports a failing `xdg-open`, would be lost);
reaping at the next call (zombies until then). It is never called by
the library: `~show` decides.

**The listener's loop (review 3, 2 and 10).** No `select`: it cannot
watch a descriptor numbered 1024 or more (FD_SETSIZE; EINVAL, every
`authorize` failed in a process with many open files). OCaml's `Unix`
has no `poll`. The sockets are nonblocking and tried in turn; when none
had anything, a pause of 1 ms, doubled while idle up to 50 ms, never past
the nearest deadline (at most 20 wake-ups a second while waiting for the
user, each a few system calls answering EAGAIN; up to 50 ms of latency,
invisible to a person). The limits are as before (8 KiB heads, the read
deadline per connection, 8 connections, 64 requests, the overall
timeout). Rejected: a thread per connection with blocking reads and
`SO_RCVTIMEO` (`accept` ignores `SO_RCVTIMEO` on macOS and FreeBSD, so
the acceptor needs a wake-up trick; stopping a reader blocked in another
thread means `shutdown` from outside, racing with its `close`); `select`
when every descriptor is below 1024 and something else otherwise (two
paths, the second the one never tested); a `poll` binding (C stubs, a
dependency for one call). The wait runs in a thread of its own, whose
mask blocks `SIGPIPE`: a write to a browser gone fails with `EPIPE`, and
the signal, generated for the writing thread (POSIX `send()`), stays
pending there and is discarded when the thread ends (Linux). Before, the
process's disposition was set to ignore while waiting, from whatever
thread ran the wait, and restored after (another thread's change undone).
Rejected: `MSG_NOSIGNAL` (not in OCaml's `Unix`); blocking the signal in
the caller's thread and consuming it with `sigwait` (`Thread.wait_signal`)
before restoring the mask (a SIGPIPE pending for the process, or one the
runtime has recorded, can make `sigwait` wait forever). Cancellation:
the listener's state is atomic (idle, waiting, closing, closed); `close`
from another thread during a wait marks it, the wait sees it at its next
pause, returns a cancelled `No_credentials` and closes the socket itself
(never under a thread using it); `authorize ?listener` lets a runner's
cancellation close it (the guide's Lwt, Eio and Async examples). Every
accepted connection is closed on every path (review 3, 1), and a peer
that resets its connection is gone, not an error: the outcome already
computed is kept (a redirect whose page could not be sent still gives
its code).

**The file.** `save` writes a new file in the same directory
(`O_CREAT|O_EXCL|O_CLOEXEC`, mode 0600, `fchmod` 0600 against the umask,
`fsync`), then renames it over the path: an existing file of another
mode is replaced, a symbolic link is replaced rather than followed.
`load` reads a regular file of 64 KiB at most (opened with `O_NONBLOCK`,
so that a FIFO's opening does not wait for a writer, then `fstat`), every
failure an `Error` (review 3, 5). Errors name the path, never the
contents.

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

With `~subject`, `~scopes` is required and `~subject` must not be empty
(review 3, 7): `Invalid_argument` from `service_account` and
`impersonated`, `Invalid_credentials` from `of_file` and `default`,
before any request. Delegating `cloud-platform` (the default otherwise)
is almost never what a domain allows, and Google answers
`unauthorized_client` without saying why. Rejected: documenting only.

An `impersonated_service_account` file's own `scopes` (review 3, 6), as
google-auth 2.62.0 (the gcloud CLI's bundled copy; `main` has the same
`from_impersonated_service_account_info`): `of_file` takes the caller's
`~scopes` when given and not empty, else the file's (its
`load_credentials_from_file`: `scopes or info.get("scopes")`); `default`
takes the file's when it has some, else the caller's (its `default()`
loads the file without scopes, then `with_scopes_if_required` scopes
only credentials that have none). With `~subject`, the caller's (Python
cannot delegate from this file; the file's scopes are meant for the
service account's own token).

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
| No silent browser | `test/consent` ("open_browser" with a fake `xdg-open` on `PATH`: the URL its only argument; non-Google URLs, `file:` and URLs with spaces refused; a directory or a file without the permission named `xdg-open` earlier in `PATH` skipped; a command running on reaped when it exits); the library never calls it |
| Delegation: `sub` where expected, refusals | `test/auth` ("domain-wide delegation": with a key, keyless with `signJwt`, denied, another universe, `of_file`; "~subject through the chain": key file, impersonated file, user and metadata refused without a request; "scopes of an impersonated file": `~subject` without `~scopes` or empty refused, the scopes asked for) |
| Peers resetting, the listener above descriptor 1024, SIGPIPE, cancellation (review 3) | `test/consent` ("peers resetting their connection": RSTs, descriptors counted; "SIGPIPE": the disposition read from `/proc` by another thread, a counting handler; "cancelling a wait"); `test/consent/test_consent_fds` (1100 descriptors open) |
| Who consented (review 3, 3) | `test/auth` ("the account that consented": ID tokens of the account, another, unverified or missing e-mail, expired, another audience or issuer, not decodable; `check_login_hint` by e-mail and by `sub`; the ID token in no error) |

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

- Gmail's `userId` was a required `~user_id` although Discovery gives it
  `default: me` (every Gmail method). Done (2026-12-04, openapi-gen
  `78bc31d`, which takes a path parameter's `schema.default` of a string
  or an integer as an optional argument's, `?(user_id = "me")`): the
  front end already passed the string default in the schema (a
  parameter's schema keeps Discovery's `default`), so the move to
  `78bc31d` alone made Gmail's methods take `?user_id`; `Discovery.parameter`
  now types an int32 path parameter's default (Discovery writes defaults
  as strings) and leaves its "Default:" note to openapi-gen's `@param`
  (it was written twice), and `main.ml`'s media variants bind and pass
  it as the methods do (`gen/test`: `files.shard`, `files.fetch`). Over
  the 523 documents of 2026-12-01 (five more files of the directory are
  empty or not JSON, skipped): 79 path parameters have a default, all
  Gmail's `userId` (`"me"`, also `required`); none of an integer, enum,
  boolean or 64-bit type (the generator test covers them: an enum, a
  boolean, an int64 and a uint32 one stay required). 2,538 query
  parameters in 28 APIs have one (1,975 uint32, 328 boolean, 131 enum,
  75 int32, 26 string, 2 int64, 1 repeated enum): optional arguments as
  before, the default written in their documentation, nothing sent when
  left out (the server applies it).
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

Unverified when the branch was written (the live check above has since
covered the consent flow and the three APIs with Lwt):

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
  administrator): neither with a key nor with `signJwt`;
- the ID token's claims as Google sends them for `openid email` (from
  its pages; the tests use tokens made the same way);
- the listener on macOS: there `accept` is said to inherit
  `O_NONBLOCK` (set explicitly anyway), and whether a SIGPIPE blocked in
  the writing thread stays with it, as POSIX `send()` says and Linux
  does, was not checked.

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

## On openapi-gen's OAuth 2.0 packages (2026-12-09)

openapi-gen's `openapi-oauth2` (the flows, `Make` over a runner) and
`openapi-oauth2-loopback` (the listener, which began as a port of
`Gcloud_auth_consent`'s) replace gcloud's own flow, so that a gcloud
program signs a user in as a GitHub or Cloudflare program does. Gone:
`Gcloud_auth.Consent`'s client, session, URL and redirect handling,
`Auth.exchange_code`, and `Gcloud_auth_consent`'s listener, randomness
and `authorize`. Kept in gcloud: the `grant` and `identity` types and
`Auth.of_grant` (the refreshing credentials, on gcloud's token client,
not upstream's `Make.credentials`); the client file's checks, the ID
token's claims, `check_login_hint` and the error mapping, in
`Gcloud_oauth` (`gcloud.oauth`, package `gcloud`: pure, so that
`gcloud.auth` links neither unix nor threads, and js_of_ocaml and 4.14
programs can use it); the `authorized_user` file, and `open_browser`
limited to Google's authorization URLs, in `gcloud-auth-consent`. Each
runner has `Oauth = Openapi_oauth2.Make (Token_runner) (Oauth_lock)`:
`Token_runner` sends through `http`'s client (its log, timeouts and
User-Agent), once unless the operation is idempotent, so the code
exchange is not retried.

The tests of the listener (requests, resets, SIGPIPE, descriptors above
1024, cancellation, `open_browser`'s processes) are upstream's
(`test/oauth2-loopback`), as are PKCE's (`test/oauth2`); `test/consent`
keeps the cases upstream lacks, against its modules (the verifier's
alphabet, a short random, two sessions' states, the parameters `start`
refuses), and the flow with Google's client against a simulated
browser. The live check (`checks/workspace/live_lwt.ml`) prints the
same lines; the owner ran it with these packages on 2026-12-09 (a new
consent, `GCLOUD_CHECK_WORKSPACE_WRITE=1`): all passed.

Upstream then answered the requests of this switch (openapi-gen
`c03df26`), and gcloud dropped its workarounds: `Gcloud_oauth.client`
keeps no copy of the secret (`Openapi_oauth2.client_secret`), only the
project and the clock, which `client_of_string ?now` sets for the flows
(`Openapi_oauth2.client ?now`) and for `grant` (whose `?now` went);
the runners' `.mli` name `Openapi_oauth2.S`, so `Token_runner` and
`Oauth_lock` left them; `Gcloud_oauth.error` takes the endpoint from
`Failed` (its `?url` went); `Gcloud_auth_consent.open_browser` passes
`~allowed:[authorization_endpoint]` (the bare endpoint, or one with a
fragment, now opens; another site, a longer path, `file:` are still
refused); `start`'s refusals (a parameter given twice, a scope empty or
with a space) are tested in `test/consent`; a 2xx that does not decode
has no body upstream, and the leak tests stay. The comments of
`Openapi_oauth2.S` refer to `Openapi_oauth2`'s values unqualified, which
odoc does not resolve where gcloud's runners include `S` (`TODO.md`).

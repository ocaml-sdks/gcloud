# Authentication

`Gcloud_auth` (in `gcloud`) finds and refreshes credentials, written once
over the runners' I/O; each runner has it as `Auth` (`Gcloud_lwt.Auth`,
`Gcloud_eio.Auth`, `Gcloud_async.Auth`) and makes clients from it.

## Application default credentials

`Client.default` looks where Google's libraries look, in this order:

1. the file named by `GOOGLE_APPLICATION_CREDENTIALS`;
2. gcloud's well-known file, `~/.config/gcloud/application_default_credentials.json`
   (`%APPDATA%\gcloud\...` on Windows), which
   `gcloud auth application-default login` writes;
3. the metadata server, on Google Cloud (Compute Engine, GKE, Cloud Run,
   Cloud Functions, App Engine), over plain `http` (`metadata.google.internal`,
   or `GCE_METADATA_HOST`), which needs no `~allow_http`. Off Google
   Cloud, finding none takes about 1 s (a probe of `169.254.169.254`, or
   `GCE_METADATA_IP`); `NO_GCE_CHECK=true` skips it.

<!-- example: authentication.ml default -->
```ocaml
let client () =
  Gcloud_lwt.Client.default
    ~signer_of_pem:Gcloud_auth_service_account.signer (* keys only *)
    ~quota_project:"my-billing-project" (* else the credentials' *) ()
```

Without credentials it fails with `Gcloud_runtime.Error (Auth
(No_credentials _))`. Tokens are cached, renewed 225 s before they expire
with one refresh in flight however many requests wait. The runners ask
for the token before each attempt (a retry after a backoff gets a valid
one), and a request refused with 401 is sent once more at once with a
new token, whatever its method (one renewal for all the requests
refused with the same token). Scopes default to
`cloud-platform` (`~scopes`).

A renewal is not cancelled with the request that runs it: it completes
and its token is saved, so that a refresh token that the server replaced
is kept and the new access token serves the next request. A request
cancelled while it waits for another's renewal returns at once. One
cancelled while it runs the renewal returns at once with Lwt, the
renewal going on; with Eio, it returns when the renewal ends: each token
request makes at most 3 attempts (5 to the metadata server) of 60 s each
(the `http` clients' timeout), with at most 60 s between them (a few
seconds unless the server asks for more), and a renewal makes one
request, or a few for `external_account` files and impersonation; an
`Eio.Time.with_timeout` around the request does not cut that wait
short. The same holds when the switch given to `Gcloud_eio.make` is
cancelled (another fibre of that switch failing, for example): the
renewal goes on to its end, and the switch ends after it. Async cannot
cancel a request.

| Source | File `type` | State |
|---|---|---|
| User credentials (refresh token) | `authorized_user` | checked live: tokens, renewal, a single refresh for 10 concurrent calls, a real 401, scopes, the quota project, ID tokens |
| Impersonation (IAM Credentials `generateAccessToken`, `generateIdToken`) | `impersonated_service_account`, or `Auth.impersonated` | checked live twice, with temporary service accounts (since removed) |
| Metadata server (token, project id, ID tokens, universe) | none | offline only (a fake server); not run on Google Cloud |
| Service-account key (JWT grant, self-signed JWT) | `service_account` | checked live with Lwt and Eio: the JWT grant and self-signed JWTs; needs `gcloud-auth-service-account` (`openapi-jwt`: mirage-crypto, x509) |
| Workload identity federation: file and URL subject tokens, STS, then impersonation | `external_account` | offline only |
| Federated user (refresh through STS) | `external_account_authorized_user` | offline only |
| Executable and AWS subject tokens | `external_account` | read, refused with `Unsupported` |
| A user's consent with the program's own OAuth client (Gmail, Drive, Sheets) | saved as `authorized_user` | checked live once (Lwt, Linux, a real browser): the flow, then Gmail, Sheets and Drive calls; otherwise offline with Lwt, Eio and Async, the listener run as below for each (a fake token endpoint, a simulated browser) |
| Domain-wide delegation (`~subject`), with a key or keyless (`signJwt`) | `service_account`, `impersonated_service_account` | offline only |

The quota project (billed, and whose quotas apply) is sent as
`x-goog-user-project`: `~quota_project`, else `GOOGLE_CLOUD_QUOTA_PROJECT`,
else the file's `quota_project_id`. The project a client uses when a call
names none (`Client.project`, the service layers' default) is the client's
`~project`, else `GOOGLE_CLOUD_PROJECT` (or `GCLOUD_PROJECT`), a key's
`project_id`, gcloud's configuration for its well-known file, the metadata
server's, else the quota project.

## Checks on credential files

A credential file is code-like: it says where tokens are fetched and where
they are sent. Before any request:

- a file of another universe than the caller's (`~universe_domain`, else
  `GOOGLE_CLOUD_UNIVERSE_DOMAIN`, else `googleapis.com`) is refused
  (`Gcloud_auth.check_universe`);
- federation files (`external_account`, `external_account_authorized_user`)
  are refused unless their STS and IAM Credentials URLs are
  Google's, and a subject token URL is `https` or a metadata server's
  (`169.254.0.0/16`, `fd00:ec2::254`, loopback) (`Gcloud_auth.check_urls`).
  `~trust_urls:true` skips this check: only for files from a source you
  trust as you would trust code;
- credentials are not sent over plain `http` to another machine than this
  one (`~allow_http:true` to allow: [Plain
  http](getting-started.md#plain-http)).

A file given by the program goes through the same checks:

<!-- example: authentication.ml file -->
```ocaml
(* A credential file given by the program, checked as ADC checks it. *)
let of_json json =
  match Gcloud_auth.File.of_string json with
  | Error msg -> Error msg
  | Ok file -> (
      match Gcloud_lwt.Auth.of_file (Gcloud_lwt.http ()) file with
      | Ok creds -> Ok (Gcloud_lwt.Client.of_credentials creds)
      | Error e ->
          Error (Format.asprintf "%a" Gcloud_runtime.pp_error (Auth e)))
```

## Other credentials

<!-- example: authentication.ml static -->
```ocaml
let anonymous = Gcloud_lwt.Client.make Gcloud_runtime.Anonymous
let with_key = Gcloud_lwt.Client.make (Gcloud_runtime.Api_key "AIza...")

let with_token =
  (* e.g. gcloud auth print-access-token: not refreshed *)
  Gcloud_lwt.Client.make (Gcloud_runtime.Bearer (Sys.getenv "TOKEN"))
```

Impersonating a service account from the default credentials (the caller
needs `roles/iam.serviceAccountTokenCreator` on it):

<!-- example: authentication.ml impersonate -->
```ocaml
let as_service_account email =
  let http = Gcloud_lwt.http () in
  let* source = Gcloud_lwt.Auth.default http () in
  match source with
  | Error e -> Lwt.fail (Gcloud_runtime.Error (Auth e))
  | Ok source ->
      let provider =
        Gcloud_lwt.Auth.impersonated http ~source ~lifetime:600 email
      in
      let creds =
        Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday
          ~describe:("impersonated " ^ email) provider
      in
      Lwt.return (Gcloud_lwt.Client.of_credentials creds)
```

ID tokens (to call Cloud Run services or IAP), here from the metadata
server; `Auth.impersonated_id_token` and `Auth.authorized_user_id_token`
give them from other credentials:

<!-- example: authentication.ml id-token -->
```ocaml
(* On Google Cloud: an ID token for a Cloud Run service, from the
   metadata server, to call it with. *)
let call_run_service ~url =
  let http = Gcloud_lwt.http () in
  let creds =
    Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday ~describe:"ID token"
      (Gcloud_lwt.Auth.Metadata.id_token http ~audience:url ())
  in
  let* token = Gcloud_lwt.Auth.token creds in
  match token with
  | Ok t -> Lwt.return (Gcloud_lwt.Auth.headers creds t)
  | Error e -> Lwt.fail (Gcloud_runtime.Error (Auth e))
```

## User credentials and Workspace APIs

Gmail, Drive, Sheets and the other Workspace APIs act on a user's data:
their scopes are granted by that user to an OAuth client
(`gcloud auth application-default login` uses gcloud's own, meant for
Cloud scopes). A program gets them with its own OAuth client and the user's
consent in a browser: the flow of installed applications (authorization
code, PKCE, a redirect to `http://127.0.0.1:PORT/`). The flow is
openapi-gen's, the same for every SDK built on it: `openapi-oauth2`
(pure) and `openapi-oauth2-loopback` (the listener on 127.0.0.1,
native). `Gcloud_oauth` (in `gcloud.oauth`) gives it Google's endpoints
and checks, each runner's `Oauth` exchanges the code through its token
client (`Gcloud_lwt.Oauth`, `Gcloud_eio.Oauth`, `Gcloud_async.Oauth`),
and `gcloud-auth-consent` saves the credentials. For users of a
Workspace domain, a service account can instead act as any of them
(domain-wide delegation, below).

In the Cloud console, once, in a project of yours:

1. enable the API (APIs & Services, Library: Gmail API, Google Drive
   API, Google Sheets API);
2. configure the consent screen (Google Auth Platform, Branding and
   Audience): the app's name, and, while it is in "Testing", the users
   allowed to consent as test users (up to 100; their refresh tokens
   expire after 7 days in that state);
3. create an OAuth client of type "Desktop app" (Clients, Create
   client) and download its JSON file (`client_secret_*.json`) then: the
   console shows the secret only at creation.

<!-- example: authentication.ml consent -->
```ocaml
(* The listener blocks: in a thread of its own. Cancelling the promise
   closes the listener, which ends the wait and frees the port. *)
let authorize ~scope ~params app =
  let listener = Openapi_oauth2_loopback.listen () in
  let p, r = Lwt.task () in
  Lwt.on_cancel p (fun () -> Openapi_oauth2_loopback.close listener);
  Lwt.on_any
    (Lwt_preemptive.detach
       (fun () ->
         Openapi_oauth2_loopback.authorize ~listener ~show:print_endline
           ~scope ~params
           (Gcloud_oauth.oauth_client app))
       ())
    (Lwt.wakeup_later r) (Lwt.wakeup_later_exn r);
  p

let ok = function
  | Ok v -> Lwt.return v
  | Error e -> Lwt.fail (Gcloud_runtime.Error (Auth e))

let oauth r = ok (Result.map_error Gcloud_oauth.error r)

(* A user's consent, once: the URL printed (not opened), the redirect
   to a listener on 127.0.0.1, the account checked, the credentials
   saved with mode 0600. *)
let login ~client_file ~credentials_file ~user =
  let* app =
    ok
      (Gcloud_oauth.client_of_string
         (In_channel.with_open_bin client_file In_channel.input_all))
  in
  (* openid and email: who consented, to compare with the login_hint. *)
  let scope =
    [ "openid"; "email"; "https://www.googleapis.com/auth/gmail.readonly" ]
  in
  let params = Gcloud_oauth.params ~login_hint:user () in
  let* r = authorize ~scope ~params app in
  let* session, code = oauth r in
  let http = Gcloud_lwt.http () in
  let* token = Gcloud_lwt.Oauth.exchange http session code in
  let* token = oauth token in
  let* grant = ok (Gcloud_oauth.grant app token) in
  let* () = ok (Gcloud_oauth.check_login_hint ~login_hint:user grant) in
  match Gcloud_auth_consent.save credentials_file grant.user with
  | Error msg -> Lwt.fail_with msg
  | Ok () ->
      Lwt.return
        (Gcloud_lwt.Client.of_credentials
           (Gcloud_lwt.Auth.of_grant http grant))
```

`Gcloud_oauth.client_of_string` reads the client's file;
`Gcloud_oauth.oauth_client` is the client for `openapi-oauth2`, with
Google's endpoints; `Gcloud_oauth.params` adds what Google's
authorization URL needs (`access_type=offline`, for a refresh token,
and the `login_hint`); `Gcloud_lwt.Oauth.exchange` exchanges the code
through `Gcloud_lwt.http`'s client, with its log and timeouts (a code
works once: the request is sent again only when it was not sent at
all, such as a refused connection, never after a response or a
transport error); and
`Gcloud_oauth.grant` makes the token user credentials, the refresh token
required. `Gcloud_lwt.Oauth` is `Openapi_oauth2.Make` over
`Gcloud_lwt.http`'s client (an `Openapi_oauth2.S`), as a GitHub program
makes its own with `Github_lwt.Runner`. Its flows read the clock of the
client (`Gcloud_oauth.client_of_string ?now`, the system's by default),
as `Gcloud_oauth.grant` does. `Gcloud_oauth.error` makes
`openapi-oauth2`'s errors gcloud's, with the endpoint that answered.

The authorization URL is given to `~show`: printed here; opening a browser
is the program's choice (`Gcloud_auth_consent.open_browser url`, with
`xdg-open` or `open`, for Google's authorization page only). The listener
accepts connections from loopback addresses only, answers each request
with a fixed page, ignores other paths and hosts, and gives up after 5
minutes (`~timeout`); closing it from another thread
(`Openapi_oauth2_loopback.close`, what the promise's cancellation does
above) stops the wait within 50 ms. A request without this session's
`state` (another session's, or none: what a web page's
`<img src="http://127.0.0.1:PORT/?state=x">` sends) is ignored, so that a
web page cannot end the sign-in; with it, the user refusing
(`error=access_denied`) ends the flow with an error. The client file is
read as untrusted input, as credential files are: its URLs must be Google's (`~trust_urls:true` accepts others, which
are not used anyway), and only `googleapis.com` is supported. The code,
the PKCE verifier, the client secret and the tokens are in no error
message, no log event of the runner (the token requests carry no
body in any, `GCLOUD_LOG=trace` and a `~log` of one's own included) and
no message of its own to `Logs`, nor in the TLS library's (see [Tokens
in logs](#tokens-in-logs)).

**Who consented.** On a machine shared with other users, the
authorization URL is not private while the flow runs: `xdg-open`'s and
the browser's command lines show it (`ps`, `/proc/PID/cmdline`), and it
is printed where `~show` prints. Another local user who reads it can
open it and consent with an account of their own: Google then redirects
their browser to `127.0.0.1:PORT` (this machine's loopback), with this
session's `state`, and the program would save their refresh token as the
user's (PKCE does not prevent it: the code goes with the right session).
They can also end the flow early (an `error=` redirect). They cannot
obtain the user's own code or tokens. A web page that guesses the port
cannot end the flow: without the session's `state`, its requests are
ignored. Hence, above:
the scopes `openid` and `email` make the token response carry an ID
token, whose claims are the grant's `identity` (`sub`, `email`,
`email_verified`, `hosted_domain`), and
`Gcloud_oauth.check_login_hint` compares the account with the
`login_hint` given to `Gcloud_oauth.params` (its `sub`, or its verified
e-mail without regard to case: an alias of the account is refused),
failing when it cannot tell.
The ID token's signature is not checked: it comes straight from
Google's token endpoint over TLS in exchange for the code, the case
where OpenID Connect Core 1.0 (3.1.3.7, item 6) lets TLS server
validation stand in for the signature; `Openapi_oauth2.Id_token` checks
its issuer, audience (and authorized party, `azp`, when the token names
one, as it must when the audience has several) and expiry. Do not pass it on to others as a proof of identity.

The saved file is an `authorized_user` file, the format of gcloud's:
`GOOGLE_APPLICATION_CREDENTIALS=FILE` makes it what `Client.default`
uses, or the program loads it:

<!-- example: authentication.ml consent-load -->
```ocaml
(* Later: the saved file, an authorized_user file like gcloud's. *)
let client ~credentials_file =
  match Gcloud_auth_consent.load credentials_file with
  | Error msg -> failwith msg
  | Ok user -> (
      match
        Gcloud_lwt.Auth.of_file (Gcloud_lwt.http ())
          (Gcloud_auth.File.Authorized_user user)
      with
      | Ok creds -> Gcloud_lwt.Client.of_credentials creds
      | Error e -> raise (Gcloud_runtime.Error (Auth e)))

let unread client =
  Gcloud_lwt.all client (Gmail.Users.Messages.list ~q:"is:unread" ())
```

The Workspace APIs are not packaged: `Gmail` is the methods the program
calls, generated in its project ([Generating the APIs you
use](generating.md)), from the Discovery document pruned to them:

```sh
echo users.messages.list > gmail.methods
gcloud-gen --fetch gmail v1 --methods gmail.methods   # gmail.v1.json
```

```dune
(rule
 (targets gmail.ml gmail.mli)
 (action
  (run
   gcloud-gen
   --methods
   %{dep:gmail.methods}
   %{dep:gmail.v1.json}
   -o
   gmail)))

(library
 (name gmail)
 (modules gmail)
 (libraries gcloud.runtime jsont ptime))
```

[examples/workspace](../examples/workspace/) lists and sends messages,
reads and writes a spreadsheet and lists, uploads and downloads Drive
files this way (Gmail's and Drive's media need `gcloud.media` too), with
the credentials [examples/workspace_login](../examples/workspace_login/)
saves.

`load` reads a regular file of 64 KiB at most (not a directory, a FIFO
or a device). Keep it as you would keep a password (it is written with
mode 0600): the refresh token works until the user revokes it
([myaccount.google.com/permissions](https://myaccount.google.com/permissions)),
it is unused for six months, or, for an app in "Testing", after 7 days.
Ask for the narrowest scopes. Google classifies them (its scope pages,
2026-12-04): `drive.file` (only the files the program creates, or the
user opens with it) is non-sensitive; `gmail.send`, `spreadsheets` and
`spreadsheets.readonly` are sensitive (the app is verified before users
outside the test list can grant them); `gmail.readonly`, `gmail.modify`,
`gmail.metadata`, `drive` and `drive.readonly` are restricted (verified,
and a security assessment). The user may untick some scopes: the grant's
`granted_scopes` says which were given.

To sign the user out, revoke the grant and delete the saved file:
`Gcloud_lwt.Oauth.revoke (Gcloud_lwt.http ()) (Gcloud_oauth.oauth_client
app) token` sends the refresh token of `token` (an `Openapi_oauth2.token`:
the exchange's, or one with the saved `refresh_token`), which ends the
grant and the access tokens that it gave, or else its access token, to
Google's revocation endpoint
(`Gcloud_oauth.revocation_endpoint`); a 5xx or a transport error is
retried. Google answers a token that it no longer knows with an
`invalid_token` error: either way, the token no longer works.

The listener is blocking: run it in a thread with Eio and Async too,
and exchange the code with their instances, `Gcloud_eio.Oauth` and
`Gcloud_async.Oauth`. Eio cannot cancel a system thread, nor Async a
deferred: the listener is closed from the fiber, or when `stop` is
determined.

<!-- example: authentication.ml consent-eio -->
```ocaml
(* Cancelled, the fiber closes the listener: the thread's wait ends. *)
let authorize_eio ~sw ~scope ~params app =
  let listener = Openapi_oauth2_loopback.listen () in
  let p =
    Eio.Fiber.fork_promise ~sw (fun () ->
        Eio_unix.run_in_systhread (fun () ->
            Openapi_oauth2_loopback.authorize ~listener ~show:print_endline
              ~scope ~params
              (Gcloud_oauth.oauth_client app)))
  in
  match Eio.Promise.await_exn p with
  | r -> r
  | exception e ->
      Openapi_oauth2_loopback.close listener;
      raise e

(* The code exchanged with Eio's instance. *)
let login_eio ~sw ~conn ~scope ~params app =
  match authorize_eio ~sw ~scope ~params app with
  | Error e -> Error (Gcloud_oauth.error e)
  | Ok (session, code) -> (
      match Gcloud_eio.Oauth.exchange (Gcloud_eio.http conn) session code with
      | Error e -> Error (Gcloud_oauth.error e)
      | Ok token -> Gcloud_oauth.grant app token)
```

<!-- example: authentication.ml consent-async -->
```ocaml
(* Async cannot cancel a deferred: [stop] closes the listener. *)
let authorize_async ?(stop = Async.Deferred.never ()) ~scope ~params app =
  let listener = Openapi_oauth2_loopback.listen () in
  Async.upon stop (fun () -> Openapi_oauth2_loopback.close listener);
  Async.In_thread.run (fun () ->
      Openapi_oauth2_loopback.authorize ~listener ~show:print_endline ~scope
        ~params
        (Gcloud_oauth.oauth_client app))

(* The code exchanged with Async's instance. *)
let login_async ?stop ~scope ~params app =
  Async.Deferred.bind (authorize_async ?stop ~scope ~params app) ~f:(function
    | Error e -> Async.return (Error (Gcloud_oauth.error e))
    | Ok (session, code) ->
        Async.Deferred.map
          (Gcloud_async.Oauth.exchange (Gcloud_async.http ()) session code)
          ~f:(function
            | Error e -> Error (Gcloud_oauth.error e)
            | Ok token -> Gcloud_oauth.grant app token))
```

**Domain-wide delegation.** A Workspace administrator allows a service
account's client id the scopes it may use for any user of the domain
(Admin console, Security, API controls, Domain-wide delegation). Then
`~subject:"user@your-domain"` names the user: with a key
(`Auth.service_account`, `Auth.of_file`, `Client.default`), the JWT
carries the user as `sub`; keyless, `Auth.impersonated ~subject` has IAM
Credentials sign that JWT (`signJwt`; the source needs
`roles/iam.serviceAccountTokenCreator` on the service account), as
Google's libraries do, and an `impersonated_service_account` file with
`~subject` does the same. `~scopes` is required with `~subject` (the
scopes the administrator allowed; `cloud-platform`, the default
otherwise, almost never is, and Google's `unauthorized_client` would not
say so), and an empty `~subject` is refused, before any request. The
metadata server's credentials cannot delegate: impersonate the attached
service account instead.

<!-- example: authentication.ml delegation -->
```ocaml
(* Domain-wide delegation: a service account acting as a Workspace user,
   keyless (signJwt, with the default credentials as the source). *)
let as_user ~service_account ~user =
  let http = Gcloud_lwt.http () in
  let* source = Gcloud_lwt.Auth.default http () in
  match source with
  | Error e -> Lwt.fail (Gcloud_runtime.Error (Auth e))
  | Ok source ->
      let provider =
        Gcloud_lwt.Auth.impersonated http ~source ~subject:user
          ~scopes:[ "https://www.googleapis.com/auth/gmail.readonly" ]
          service_account
      in
      Lwt.return
        (Gcloud_lwt.Client.of_credentials
           (Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday
              ~describe:("delegated " ^ user) provider))
```

User credentials, federation and the metadata server with `~subject` are
refused (`Unsupported`), as is delegation in another universe.

## Tokens in logs

gcloud's own request log (`GCLOUD_LOG`, a client's `~log`) has methods,
URLs (secret query parameters redacted: `Gcloud_runtime.log_redact`),
statuses and errors, never headers. Its events carry the bodies too,
which `GCLOUD_LOG=debug` and `info` do not print. Secret operations
(`Openapi_runtime.op.secret`) are the exception: their events carry no
body, neither the request's nor the response's, whatever the logger,
`GCLOUD_LOG=trace` or a `~log` of one's own that reads bodies
(`Openapi_runner.Log.body`). They are:

- every request of the token clients (the runners' `http`: the metadata
  server, OAuth 2.0 and STS token endpoints, IAM Credentials as a
  credentials source, impersonation included), whose bodies are client
  secrets, signed assertions, refresh and access tokens;
- the generated operations whose bodies hold secrets or credentials:
  - Secret Manager's `access` of a secret version
    (`Projects.Secrets.Versions.access` and
    `Projects.Locations.Secrets.Versions.access`, and so the layer's
    `access`, `get` and `get_opt`), `addVersion` (`Projects.Secrets` and
    `Projects.Locations.Secrets`, and so the layer's `add_version`), whose
    request carries the payload, and `enableManagedRotation` (the same
    two), whose request may carry a Cloud SQL user's password;
  - IAM Credentials' `generateAccessToken`, `generateIdToken`,
    `signBlob` (and so Storage's `iam_signer`) and `signJwt`;
  - Storage's `projects.hmacKeys.create`, whose answer has the key's
    secret;
  - Firestore's `projects.databases.userCreds.create` and
    `resetPassword`, whose answers have the generated password.

`GCLOUD_LOG=trace` prints the bodies of the other API requests and
responses: the application's data (Pub/Sub messages, Firestore
documents, BigQuery rows, log entries...), which may be confidential.
It is for debugging, never for logs that are kept.
Nothing reaches `Logs` from the runners and httpc (Eio's runner, the
default backend of Lwt's and Async's, and the gRPC runners), over plain
HTTP and over TLS (measured with a reporter recording every message at
`Debug`). The `tls` library, whose engine httpc drives, would hex-dump
every record at `Debug` through its source `tls.tracing`, the decrypted
requests and responses included (bodies, the `Authorization: Bearer`
header, a token endpoint's response with its access token) and the
session's secrets; httpc puts that source back to `Info` before each use
of the `tls` library, so that `Logs.set_level (Some Logs.Debug)` does
not turn it on, unless the httpc client's config says
`tls_tracing = true` (which turns the dumps on for the whole program,
every client and server having to ask for them: one that does not
silences them for all). Under js_of_ocaml, the requests go through the
browser's or Node's `fetch`, which logs nothing through `Logs`.

The Cloud Logging reporter leaves the HTTP stacks' details out by
default ([Cloud Logging](services/logging.md)).

## Emulators

An emulator takes an anonymous client whose `~base_url` replaces every
API's host (plain `http` to `localhost`; another host, such as a
container's, needs `~allow_http:true`: [Plain
http](getting-started.md#plain-http)):

<!-- example: authentication.ml emulator -->
```ocaml
(* An emulator: an anonymous client, every request to its address. *)
let pubsub_emulator () =
  Gcloud_lwt.Client.make ~base_url:"http://localhost:8085/" ~project:"test"
    Gcloud_runtime.Anonymous
```

`Gcloud_pubsub_lwt.emulator_client ()` (and the Eio and Async ones) reads
`PUBSUB_EMULATOR_HOST` as the official clients do, and allows plain
`http` to its host, whichever it is. Whether the Pub/Sub and
Datastore emulators answer the REST API was not checked here.

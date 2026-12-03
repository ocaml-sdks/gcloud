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
   Cloud Functions, App Engine). Off Google Cloud, finding none takes about
   1 s (a probe of `169.254.169.254`); `NO_GCE_CHECK=true` skips it.

<!-- example: authentication.ml default -->
```ocaml
let client () =
  Gcloud_lwt.Client.default
    ~signer_of_pem:Gcloud_auth_service_account.signer (* keys only *)
    ~quota_project:"my-billing-project" (* else the credentials' *) ()
```

Without credentials it fails with `Gcloud_runtime.Error (Auth
(No_credentials _))`. Tokens are cached, renewed 225 s before they expire
with one refresh in flight however many requests wait, and a request
refused with 401 is sent once more with a new token. Scopes default to
`cloud-platform` (`~scopes`).

| Source | File `type` | State |
|---|---|---|
| User credentials (refresh token) | `authorized_user` | checked live: tokens, renewal, a single refresh for 10 concurrent calls, a real 401, scopes, the quota project, ID tokens |
| Impersonation (IAM Credentials `generateAccessToken`, `generateIdToken`) | `impersonated_service_account`, or `Auth.impersonated` | checked live once, with a temporary service account (since removed) |
| Metadata server (token, project id, ID tokens, universe) | none | offline only (a fake server); not run on Google Cloud |
| Service-account key (JWT grant, self-signed JWT) | `service_account` | offline only (the check project's organisation forbids keys); needs `gcloud-auth-service-account` (mirage-crypto, x509) |
| Workload identity federation: file and URL subject tokens, STS, then impersonation | `external_account` | offline only |
| Federated user (refresh through STS) | `external_account_authorized_user` | offline only |
| Executable and AWS subject tokens | `external_account` | read, refused with `Unsupported` |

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
  one (`~allow_http:true` to allow).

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

## Tokens in logs

gcloud's own request log (`GCLOUD_LOG`, a client's `~log`) has methods,
URLs (secret query parameters redacted: `Gcloud_runtime.log_redact`),
statuses and errors, never headers or bodies. What reaches `Logs`
depends on the runner's HTTP stack (openapi-gen a3214d6, the pinned
version; `test/io/test_logs_*`, a recording reporter at `Debug`):

- Lwt with curl (`openapi-lwt-curl`) and Async: nothing.
- Lwt with cohttp (`openapi-lwt-cohttp`): nothing from openapi-lwt-cohttp
  (before openapi-gen a3214d6 it wrote and read through cohttp-lwt-unix's
  `Io`, which logs every line at `Debug`, source `cohttp.lwt.io`: tokens
  and bodies). Measured over plain HTTP; its TLS (conduit-lwt-unix's
  choice of library) was not.
- Eio: nothing from openapi-eio (before openapi-gen ec58257 it wrote and
  read through cohttp-eio's IO, which logs every line at `Debug`, source
  `cohttp.eio.io`); but over TLS, the `tls` library's `tls.tracing`
  source hex-dumps every record at `Debug`, the decrypted application
  data included (`application-data-out`, `application-data-in`): the
  `Authorization: Bearer` header, request and response bodies, and the
  session's traffic secrets. Measured live (2026-12-03): the access token
  and a response's body found in its hexdumps of one request.

With `Logs` at `Debug` (`Logs.set_level (Some Debug)` sets every source),
keep `tls.tracing` (Eio) at `Info` or above (`Logs.Src.set_level`) wherever the messages go; the Cloud
Logging reporter leaves the HTTP stacks' details out by default
([Cloud Logging](services/logging.md)).

## Emulators

An emulator takes an anonymous client whose `~base_url` replaces every
API's host (requests to `localhost` may carry credentials over `http`;
other hosts need `~allow_http:true`):

<!-- example: authentication.ml emulator -->
```ocaml
(* An emulator: an anonymous client, every request to its address. *)
let pubsub_emulator () =
  Gcloud_lwt.Client.make ~base_url:"http://localhost:8085/" ~project:"test"
    Gcloud_runtime.Anonymous
```

`Gcloud_pubsub_lwt.emulator_client ()` (and the Eio and Async ones) reads
`PUBSUB_EMULATOR_HOST` as the official clients do. Whether the Pub/Sub and
Datastore emulators answer the REST API was not checked here.

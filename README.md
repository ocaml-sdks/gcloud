# gcloud: Google APIs from OCaml

Bindings to Google APIs generated from their Discovery documents, with the
OpenAPI generator, runtime and runners of the Cloudflare bindings
(`~/tmp/cloudflare`). Phases 0 and 1 of `PLAN.md`: one thin slice, end to
end, then the generator on every Discovery document. Decisions and open
problems: `dev/notes/phase0.md`, `dev/notes/phase1.md`; sizes:
`dev/notes/size.md`.

## What exists

- `gen/`: the generator.
  - `src/discovery.ml`: Discovery documents rewritten into the OpenAPI form
    the generator reads, with `x-google-*` extensions.
  - `src/profile_google.ml`: the generator profile for Google APIs.
  - `src/main.ml`: `gcloud-gen`, one library per API version: a module
    per schema (`Gcloud_storage_v1.Bucket`) and per resource, nested as
    the resources are (`Gcloud_pubsub_v1.Projects.Topics`).
  - `spec/`: the Discovery documents generated from, pinned to a commit of
    `googleapis/discovery-artifact-manager` (`spec/VERSION`). `apis` lists
    the API versions generated; `pages.json` the items member of the
    paginated methods the generator's rule does not resolve.
  - `test/`: the generator on a synthetic Discovery document.
- `api/<api>/<version>/`: the generated libraries (committed), e.g.
  `gcloud-api.storage.v1` (`Gcloud_storage_v1.Objects.list`): 12 API
  versions (`gen/apis`), Compute's included. Every Discovery document
  generates (`dev/notes/phase1.md`). Operations perform no I/O: they
  return a `Gcloud_runtime.op`.
- `runtime/`: `Gcloud_runtime` (credentials, Google's errors), and the
  runners `Gcloud_lwt`, `Gcloud_eio` and `Gcloud_async` (compiled, not
  tested), thin layers over Cloudflare's.
  - `auth/`: `Gcloud_auth` (`gcloud.auth`), application default
    credentials, written once over the runners' I/O.
  - `auth/service_account/`: RS256 for service-account keys
    (`gcloud.auth-service-account`: mirage-crypto-pk, x509).
- `test/`: `Gcloud_runtime` offline (errors, credentials, URLs);
  `test/auth/`: credentials against a local fake of the token endpoints,
  metadata server, IAM Credentials and STS, with Lwt and Eio.
- `checks/live/`: anonymous live checks (Discovery API, a public bucket).
- `checks/auth/`: which application default credentials this machine has.
- `vendor/cloudflare`: a symlink to the `gcloud-support` worktree of the
  Cloudflare repository, built as a vendored directory (only what is used).

```ocaml
let client = Gcloud_lwt.Client.make Gcloud_runtime.Anonymous in
Gcloud_lwt.run client
  (Gcloud_storage_v1.Objects.list ~bucket:"gcp-public-data-landsat" ~max_results:3 ())
```

## Authentication

Application default credentials (ADC), as Google's libraries find them:
`GOOGLE_APPLICATION_CREDENTIALS`, then gcloud's
`application_default_credentials.json`, then the metadata server.
Supported files: `authorized_user`, `service_account` (with
`gcloud.auth-service-account`), `impersonated_service_account`,
`external_account` (file and URL subject tokens). Tokens are cached,
renewed 225 s before expiry with one refresh in flight, and a request
refused with 401 is retried once with a new token.

```ocaml
let* client =
  Gcloud_lwt.Client.default
    ~signer_of_pem:Gcloud_auth_service_account.signer (* keys only *) ()
in
Gcloud_lwt.run client (Gcloud_pubsub_v1.Projects.Topics.list ~project:"projects/p" ())
```

`Gcloud_lwt.Auth` (`Gcloud_eio.Auth`, ...) has the sources one by one
(metadata server, impersonation, ID tokens, STS) and
`Client.of_credentials`. Details and sources: `dev/notes/auth.md`.

## Building and testing

```sh
dune build
dune test                                  # gen/test and test/
./_build/default/checks/live/live_lwt.exe  # network, no credentials
./_build/default/checks/live/live_eio.exe
./_build/default/checks/auth/auth_check.exe # prints the ADC source; no token
```

## Regenerating

```sh
gen/gen-api.sh            # api/ from gen/spec/ (then git status: no change expected)
gen/update-spec.sh [REV]  # gen/spec/ from discovery-artifact-manager at REV, then gen-api.sh
```

To add an API version, add a line to `gen/apis`, then run
`gen/update-spec.sh` with the pinned commit (`gen/spec/VERSION`).
`dev/doccheck/doccheck.sh DISCOVERY.json...` runs odoc on the descriptions
of documents.

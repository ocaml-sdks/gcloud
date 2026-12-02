# gcloud: Google APIs from OCaml

Bindings to Google APIs generated from their Discovery documents, with the
OpenAPI generator, runtime and runners of the Cloudflare bindings
(`~/tmp/cloudflare`). Phases 0 to 2 of `PLAN.md` (one thin slice, the
generator on every Discovery document, application default credentials)
and the first half of Phase 3 (pages, long-running operations, errors and
retries). Decisions and open problems: `dev/notes/phase0.md`,
`phase1.md`, `auth.md`, `phase3.md`; sizes: `dev/notes/size.md`.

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
    paginated methods the generator's rule does not resolve;
    `annotations/` the result types of long-running operations
    (`dev/tools/lro_annotations.py`) and the proto3 presence of members
    (`dev/tools/presence_annotations.py`), from the protos.
  - `test/`: the generator on a synthetic Discovery document.
- `api/<api>/<version>/`: the generated libraries (committed), e.g.
  `gcloud-api.storage.v1` (`Gcloud_storage_v1.Objects.list`): 12 API
  versions (`gen/apis`), Compute's included. Every Discovery document
  generates (`dev/notes/phase1.md`). Operations perform no I/O: they
  return a `Gcloud_runtime.op`.
- `runtime/`: `Gcloud_runtime` (`gcloud.runtime`: credentials, Google's
  errors), and the runners `Gcloud_lwt`, `Gcloud_eio` and `Gcloud_async`
  (`gcloud-lwt`, `gcloud-eio`, `gcloud-async`; Async compiled, not
  tested), thin layers over Cloudflare's.
  - `auth/`: `Gcloud_auth` (`gcloud.auth`), application default
    credentials, written once over the runners' I/O.
  - `auth/service_account/`: RS256 for service-account keys
    (`gcloud-auth-service-account`: mirage-crypto-pk, x509).
- `test/`: `Gcloud_runtime` offline (errors and their details,
  credentials, URLs); `test/auth/`: credentials against a local fake of
  the token endpoints, metadata server, IAM Credentials and STS;
  `test/io/`: pages, operations and retries against a local fake of the
  APIs; each with Lwt and Eio.
- `checks/live/`: anonymous live checks (Discovery API, a public bucket).
- `checks/live_api/`: live checks with credentials, creating and deleting
  `gcloud-ocaml-check-*` resources in `GCLOUD_CHECK_PROJECT` (Pub/Sub,
  Secret Manager, Storage, Cloud Run, Logging read only, presence,
  errors).
- `checks/auth/`: which application default credentials this machine has.
- `vendor/cloudflare`: a symlink to the `gcloud-support` worktree of the
  Cloudflare repository, built as a vendored directory (only what is used).

```ocaml
let client = Gcloud_lwt.Client.make Gcloud_runtime.Anonymous in
Gcloud_lwt.run client
  (Gcloud_storage_v1.Objects.list ~bucket:"gcp-public-data-landsat" ~max_results:3 ())
```

## Records

Members are `option`s, except in APIs with hand-written protos (7 of the
12: Pub/Sub, Secret Manager, Run, IAM, IAM Credentials, Resource Manager,
Logging), where a member matched to a proto3 field without presence (a
plain scalar, enum, list or map) is a plain value: absent from JSON is its
zero value (`""`, `0`, `false`, `[]`, an empty map, the enum's first
constructor, usually `*_UNSPECIFIED`), and the zero value is not sent
(PLAN 6.6, `dev/notes/presence-impl.md`). `make` takes every member as an
optional argument. To set a plain member to zero in an update, name it in
`updateMask`. A response trimmed by `fields`, a view or a read mask reads
as zero where a member is left out.

```ocaml
let topic = Gcloud_pubsub_v1.Topic.make ~name:"projects/p/topics/t" () in
(* topic.labels : string Gcloud_runtime.String_map.t (empty),
   topic.message_retention_duration : string option (a Duration) *)
```

## Pages, operations, errors

- A paginated method returns a `('response, 'item) Gcloud_runtime.Page.t`:
  `run` gives one page (`items`, `next_page_token` and the whole
  `response`, e.g. Storage's `prefixes`); `Gcloud_lwt.fold_pages`, `all`
  and `items` (an `Lwt_seq.t`; a `Seq.t` with Eio, a pipe with Async)
  follow the page tokens, in the query or in the request body.
- A method starting a long-running operation returns an
  `'a Gcloud_runtime.Operation.t`; `Gcloud_lwt.Operation.wait` polls it
  (the API's `operations.get`, backoff with jitter, a deadline) and
  returns its result: the resource where `gen/annotations` gives its type,
  `unit` for `google.protobuf.Empty`, JSON otherwise
  (`Gcloud_runtime.Operation.with_result` types it). Compute's operations
  are waited for with their `wait` method. `Operation.cancel` where the API
  can.
- Errors are `Gcloud_runtime.Error`; `Gcloud_runtime.Details` reads the
  standard details (`ErrorInfo`, `RetryInfo`, `BadRequest`, ...). Requests
  are retried (transport errors, 408, 429, 5xx; `Retry-After`, else
  `RetryInfo`) only if idempotent by their HTTP method, unless
  `~idempotent:true`.

```ocaml
let* topics = Gcloud_lwt.all client (Topics.list ~project:"projects/p" ()) in
let* folder =
  Gcloud_lwt.Operation.run_and_wait client
    (Gcloud_storage_v1.Folders.rename ~bucket ~source_folder:"a/"
       ~destination_folder:"b/" ())
in
```

## Authentication

Application default credentials (ADC), as Google's libraries find them:
`GOOGLE_APPLICATION_CREDENTIALS`, then gcloud's
`application_default_credentials.json`, then the metadata server.
Supported files: `authorized_user`, `service_account` (with
`gcloud-auth-service-account`), `impersonated_service_account`,
`external_account` (file and URL subject tokens),
`external_account_authorized_user`. Tokens are cached, renewed 225 s
before expiry with one refresh in flight, and a request refused with 401
is retried once with a new token. The quota project (the file's
`quota_project_id`, `GOOGLE_CLOUD_QUOTA_PROJECT`) is sent as
`x-goog-user-project`. Off Google Cloud, finding no credentials takes
about 1 s (the metadata server probe); set `NO_GCE_CHECK=true` to skip it.

```ocaml
let* client =
  Gcloud_lwt.Client.default
    ~signer_of_pem:Gcloud_auth_service_account.signer (* keys only *) ()
in
Gcloud_lwt.run client (Gcloud_pubsub_v1.Projects.Topics.list ~project:"projects/p" ())
```

`Gcloud_lwt.Auth` (`Gcloud_eio.Auth`, ...) has the sources one by one
(metadata server, impersonation, ID tokens, STS) and
`Client.of_credentials`. Checked live with user credentials
(`checks/auth/live_lwt.exe`, `live_eio.exe`); details and sources:
`dev/notes/auth.md`.

## Packages

As the Cloudflare project's (`dune-project`; the `cloudflare-api*` and
`cloudflare-gen` packages are the vendored ones):

| Package | Libraries | Depends on |
|---|---|---|
| `gcloud` | `gcloud.runtime`, `gcloud.auth`, `gcloud.media` | jsont, bytesrw, cloudflare-api |
| `gcloud-lwt` | `gcloud-lwt` | gcloud, cloudflare-api, cloudflare-api-lwt (link a backend, e.g. cloudflare-api-lwt-curl), lwt |
| `gcloud-eio` | `gcloud-eio` | gcloud, cloudflare-api, cloudflare-api-eio, eio, x509 |
| `gcloud-async` | `gcloud-async` | gcloud, cloudflare-api, cloudflare-api-async, async_kernel, core |
| `gcloud-auth-service-account` | `gcloud-auth-service-account` | gcloud, mirage-crypto-pk, mirage-crypto-rng, x509 |
| `gcloud-api` | `gcloud-api.<api>.<version>` | gcloud, jsont |
| `gcloud-gen` | `gcloud-gen` (executable) | cloudflare-gen, yojson |

Tests are in the package of what they exercise: `test/auth` in
`gcloud-auth-service-account`, `gcloud-lwt` and `gcloud-eio`; `test/` and
`test/io` in `gcloud-api`; `gen/test` in `gcloud-gen`. `test/media` (in
progress) is still in `gcloud` but links `gcloud-lwt`, `gcloud-eio` and
`gcloud-api.storage.v1`: it belongs in `gcloud-api`.

## Building and testing

```sh
dune build
dune test                                  # gen/test and test/
./_build/default/checks/live/live_lwt.exe  # network, no credentials
./_build/default/checks/live/live_eio.exe
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/live_api/live_lwt.exe  # creates and deletes
GCLOUD_CHECK_PROJECT=p ./_build/default/checks/live_api/live_eio.exe  # resources in p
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

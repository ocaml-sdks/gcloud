# Secret Manager

`gcloud-services.secretmanager` (`Gcloud_secretmanager`): secrets and their
versions. A functor (`Gcloud_secretmanager.Make`) with an instance per
runner: `Gcloud_secretmanager_lwt`, `Gcloud_secretmanager_eio`,
`Gcloud_secretmanager_async` (`gcloud-services-{lwt,eio,async}.secretmanager`).

## What it offers

- **Reading a secret**: `get client "db-password"` (the `latest` version, or
  `~version`), `get_opt` (`None` if the secret or version does not exist),
  `access` (the data, the version's full name and its CRC32C).
- **Secrets**: `create` (automatic or user-managed replication, labels,
  `ttl` or `expire_time`: not both, `Invalid_argument`), `get_secret`,
  `exists`, `update_labels` (with an optional etag), `delete`,
  `fold_secrets` and the instances' `secrets` stream (`filter` as the
  API's).
- **Versions**: `add_version` (sent with its CRC32C, which the server
  checks), `get_version`, `enable_version`, `disable_version`,
  `destroy_version`, `fold_versions`, `versions`.
- **Checksums**: the CRC32C is sent on `add_version` and checked on
  `access` when the server gives one (always, for versions added with or
  without one); a mismatch fails with `Other (Unexpected _)`
  (`Gcloud_media.checksum_mismatch`).
- **Regional secrets**: `~location:"europe-west1"` (or a full name
  `projects/P/locations/L/secrets/S`): requests go to the location's
  endpoint, `https://secretmanager.L.rep.googleapis.com/` (the global one
  refuses them): the runners send every Secret Manager request naming a
  location there (`Gcloud_runtime.Endpoint.resolve`), the generated
  layer's too.
- **Errors**: `is_not_found`, `is_already_exists`, `is_failed_precondition`
  (a disabled or destroyed version, a stale etag).
- **Logs**: `access`, `get` and `get_opt` read a version with the
  generated `access`, and `add_version` adds one with `addVersion`
  (global or regional), secret operations: their bodies, the payload's,
  are in no log event, whatever the logger (`GCLOUD_LOG=trace` prints
  the others'). So is the generated `enableManagedRotation`, whose
  request may carry a Cloud SQL user's password.

## Examples

Lwt:

<!-- example: secretmanager.ml lwt -->
```ocaml
let* client = Gcloud_lwt.Client.default () in
let* password = Gcloud_secretmanager_lwt.get client "db-password" in
let* token =
  Gcloud_secretmanager_lwt.get_opt ~version:"3" client "api-token"
in
```

Eio:

<!-- example: secretmanager.ml eio -->
```ocaml
let client = Gcloud_eio.Client.default conn in
let password = Gcloud_secretmanager_eio.get client "db-password" in
let _ =
  Gcloud_secretmanager_eio.create ~location:"europe-west1" client "regional"
in
let _ =
  Gcloud_secretmanager_eio.add_version ~location:"europe-west1" client
    "regional" "s3cr3t"
in
```

Async:

<!-- example: secretmanager.ml async -->
```ocaml
Gcloud_secretmanager_async.get client "db-password" >>| fun password ->
```

## Limits

- Names returned by the API carry the project's number
  (`projects/123456/secrets/S`), whatever was sent; they are accepted back.
- Not retried after 5xx or transport errors: `create`, `add_version` (it
  would add two versions), `update_labels`; but a request that httpc did
  not send at all is sent again. A retried `delete` whose first
  attempt went through answers `NOT_FOUND`.
- Payloads are at most 64 KiB and held in memory.
- js_of_ocaml: builds and runs with the Lwt instance (CRC32C in OCaml).

## The generated layer

IAM, rotation, annotations, version aliases, customer-managed keys:
`Gcloud_secretmanager_v1`, run with the same client (a regional
secret's operations go to its endpoint by themselves); `resolve` gives a
secret's full name:

<!-- example: secretmanager.ml generated -->
```ocaml
let* name =
  Gcloud_secretmanager_lwt.resolve ~location:"europe-west1" client "s"
in
Gcloud_lwt.run client
  (Gcloud_secretmanager_v1.Projects.Locations.Secrets.get_iam_policy
     ~resource:name ())
```

# Secret Manager service layer (2026-12-03)

PLAN Phase 4, `services/secretmanager/` (guide:
`doc/services/secretmanager.md`). Run unless it says otherwise.

## Shape

- `Gcloud_secretmanager`: names (`secret_name`, `version_name`,
  `location_of_name`, `endpoint`), `replication`, `payload`, `crc32c`,
  errors, `RUNNER` (`Gcloud_runtime.RUNNER` with `default_project`), `S`,
  `Make`. Metadata are the generated `Secret.t` and `Secret_version.t`
  (plain records already). Instances `Gcloud_secretmanager_{lwt,eio,async}`
  with `secrets` and `versions` streams.
- `get`/`get_opt` for the common case; `get_opt` is `None` for
  `NOT_FOUND` only (a disabled version stays an error).
- CRC32C: `Gcloud_media.Crc32c`, as an unsigned `int64`
  (`Int64.logand ... 0xFFFFFFFFL`); sent on `add_version`, checked on
  `access`; offline, a CRC with the high bit set (256 bytes 0..255:
  2621708363) and the 32 × `0xff` test vector (0x62A8AB43).
- Retries: `enable`, `disable`, `destroy` sent `~idempotent:true`;
  `create`, `add_version`, `patch` not retried after 5xx (POST/PATCH).

## Problems found

- **Regional endpoints are not generated.** Discovery lists them
  (`endpoints`: 40 `secretmanager.L.rep.googleapis.com` URLs in
  `gen/spec/secretmanager.v1.json`), the generator ignores them, and every
  operation of `Projects.Locations.Secrets` carries the global root URL
  (`api/secretmanager/v1/projects_locations_secrets.ml`, `~base_url`),
  which refuses regional names: live, 400 `INVALID_ARGUMENT` "The provided
  Project ID [projects/P/locations/europe-west1] does not match the
  expected format [projects/*]". Workaround here: `regional` sets
  `op.base_url` from the name's location (live: works). Proposed fix in
  the generator (`gen/src/discovery.ml`, `main.ml`): emit the document's
  `endpoints` (`Gcloud_secretmanager_v1.endpoint : string -> string
  option`), or give `Projects.Locations.*` operations the endpoint of the
  location in their path. Done (2026-12-03, `generator-pass-2.md`): the
  runners send Secret Manager requests naming a location to its endpoint
  (`Gcloud_runtime.Endpoint`); `regional` and `endpoint` are gone from
  this layer.
- Names come back with the project number
  (`projects/NUMBER/secrets/...`) whatever was sent; callers
  comparing names must not compare with the id-based name.

## Live (2026-12-03)

`checks/services/secretmanager/live_{lwt,eio}.exe`, 0 failures each
(Lwt 45.3 s, Eio 23.2 s): a global secret (labels, ttl → expire time,
`ALREADY_EXISTS`, `exists`, labels replaced, a stale etag →
`FAILED_PRECONDITION`), versions of 26 and 256 bytes (all byte values),
`client_specified_payload_checksum` true, `access` with the CRC32C given
and equal, a version sent with a wrong CRC32C refused (`INVALID_ARGUMENT`),
`get_opt` `None` for a missing secret and version, disable (access:
`FAILED_PRECONDITION`), enable, destroy (destroy time set; access and
enable: `FAILED_PRECONDITION`), `fold_versions` in pages of 1 and with
`state:ENABLED`, the stream with `name:` filter, delete; a regional secret
in `europe-west1` (no replication, access by full name with CRC32C,
listed in the location, the generated `get` on the global endpoint:
`INVALID_ARGUMENT`, delete). Left `gcloud-ocaml-check-*` secrets: 0 global,
0 in `europe-west1`.

Not run live: user-managed replication, `expire_time`, clearing all
labels, `delete ~etag`.

Async (2026-12-04): `checks/services/secretmanager/live_async.exe`, the
same steps with `Gcloud_secretmanager_async` (the stream a pipe), 0
failures in 15.4 s; left: 0 global, 0 in `europe-west1`.

## Offline

`test/services/secretmanager/test_sm_{lwt,eio,async}`: every operation
against an in-memory Secret Manager behind Fake_api (pages of one,
corrupted CRC32C, states, etags not checked), the same output for the
three runners. Regional base URLs are checked on the operation (a client's
`base_url` overrides them).

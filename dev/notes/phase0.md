# Phase 0: one thin slice, end to end (2026-12-01)

What was built, the decisions taken, the generator changes, and what the
Discovery-to-OpenAPI mapping leaves for Phase 1. See `PLAN.md` §2 and §3.

## Result

- `discovery:v1`, `storage:v1` and `pubsub:v1` generate and compile: 2, 86
  and 46 methods, none skipped. Not generated: Storage's 2 media variants
  (the upload of `objects.insert`, the `alt=media` download of
  `objects.get`); their metadata requests are. 20,590 lines generated.
- Live, anonymous, with the Lwt (curl) and Eio runners
  (`checks/live`):
  - `discovery.apis.list` (316 preferred APIs) and `apis.getRest` of
    `storage:v1` (decoded with the generated types: 38 schemas, 12
    resources);
  - `storage.objects.list` of `gcp-public-data-landsat`, 3 per page,
    following one `pageToken`; with a delimiter, its prefixes;
  - errors: a missing bucket (`HTTP 404: The specified bucket does not
    exist. (notFound)`, the older form), Pub/Sub without credentials (403
    `PERMISSION_DENIED`, which also shows that `{+project}` routes), an
    invalid API key on Discovery (`INVALID_ARGUMENT`, `API_KEY_INVALID` from
    the `ErrorInfo` detail) and on Storage (`keyInvalid`).
- Not checked: any authenticated call (no `gcloud` CLI nor credentials on
  this machine), so `Bearer` is only tested offline (`test/`).
- No CI: the dependency on the Cloudflare worktree is a local symlink.

## Decisions

- **Depending on the generator** (PLAN 6.2 c): `vendor/cloudflare` is a
  symlink to a worktree of the Cloudflare repository
  (`~/tmp/cloudflare-gcloud`, branch `gcloud-support`), with
  `(vendored_dirs vendor)`. Dune builds only what is used: the generator
  library, `Openapi_runtime`, `Cloudflare_runtime` and the runners. The
  absolute symlink is local: a submodule or an opam pin once the branch is
  pushed.
- **The front end and `Profile.google` live here**
  (`gen/src/discovery.ml`, `gen/src/profile_google.ml`, driver
  `gen/src/main.ml`). The Cloudflare repository only gets general hooks.
- **Hosts**: `Openapi_runtime.op` has an optional `base_url`. Generated
  code sets it to the document's `rootUrl`; the `servicePath` is part of
  the path, so that upload paths (`/upload/storage/v1/...`, absolute from
  the root) need nothing more, and an emulator replaces the host only. A
  base URL given to the runner (client) wins over the operation's, which
  wins over Cloudflare's default. `make` keeps its call shape: Cloudflare's
  generated code is unchanged. Rejected for now: the full service
  descriptor of PLAN §2 (regional and mTLS endpoints, universe domain),
  which Phase 3 can put in the same field's place; absolute URLs in `path`
  (they would break the runners' base URL).
- **One OpenAPI document per resource**: Pub/Sub has 5 request lines shared
  by 18 methods of different resources (`GET v1/{+resource}:getIamPolicy`
  by 4), which one `paths` object cannot hold. Two methods of one resource
  with the same request line would be skipped (none in the three APIs).
- **Nested modules** (`Gcloud_pubsub_v1.Projects.Topics.Snapshots`) are
  aliases written by the driver, as `cloudflare-gen --tree` does; the
  generator still works on flat groups (`projects.topics`).
- **Reserved expansion**: `{+name}` becomes `{name}` with
  `allowReserved: true`, encoded by `Openapi_runtime.path_reserved`, which
  keeps `/` and percent-encodes everything else that `path_segment` does
  (RFC 6570 would keep `?` and `#` too, which would change the URL).
- **API key**: sent as the `key` query parameter. Storage ignores the
  `x-goog-api-key` header (checked: an invalid key in the header still
  lists a public bucket; in `key=` it gives `keyInvalid`). The runners'
  logs (`CLOUDFLARE_LOG`, `?log`) show URLs, so they show the key.
- **Credentials and User-Agent** reach the runners as `Headers`
  credentials; the `User-Agent` there (`gcloud-ocaml/VERSION (OCaml
  VERSION)`) replaces the runner's Cloudflare one.
- **Errors** are decoded from the body the runner's error keeps (`Status`,
  or `Unexpected`, at most 64 KiB): `Gcloud_runtime.error` is `Api` (code,
  message, status, details as JSON, the older `errors` items) or `Other` (a
  runner error). The runners are unchanged.
- **Retries**: 408, 429 and 5xx (Cloudflare's policy also retries 409,
  which Google uses for conflicts). POST is retried too: idempotency is
  Phase 3.
- **No pagination helpers** (`Profile.google.pages = []`): list methods
  return their response record; `nextPageToken` is followed by hand.
- **Names** (provisional, PLAN 6.4): library `gcloud_<api>_<version>`,
  public name `gcloud-api.<api>.<version>`; runtime `gcloud.runtime`,
  `gcloud.lwt`, `gcloud.eio`.

## Changes in the Cloudflare worktree (`gcloud-support`, uncommitted)

| File | Why |
|---|---|
| `runtime/core/openapi_runtime.ml`, `.mli` | `op.base_url`, `make ?base_url`; `path_reserved`. |
| `runtime/cloudflare_runtime.ml`, `.mli` | `to_http`: the runner's base URL, else the operation's, else Cloudflare's. |
| `gen/src/profile.ml` | `base_url` (spec, operation -> base URL) and `reserved_paths`; `None`/`false` for the existing profiles. |
| `gen/src/normalise.ml` | `op.base_url`, `param.reserved`. |
| `gen/src/emit.ml` | `~base_url` in operations that have one; `path_reserved` for reserved parameters. |
| `gen/src/dune` | `cloudflare_gen` gets a public name, `cloudflare-gen.lib`. |

- Based on `a734d639`. On it, `gen/gen-api.sh` regenerates Cloudflare's
  `api/` byte for byte, and `dune build ./gen ./runtime ./test ./api
  ./services ./checks ./examples` and `dune runtest ./gen ./test` pass.
  `main` has since moved to `87d2b7ec`; the patch applies to it cleanly
  (`git apply --check`), not rebuilt there.
- `doc/generator.md` and `CHANGES.md` are not updated for the new profile
  fields and `op.base_url`.
- `reserved_paths` is off for Cloudflare: its spec declares
  `allowReserved` on R2's `object_key` (3 operations), whose encoding would
  change (`/` is sent as `%2F` today; worth checking against R2).
- User-visible: `op` has a new field, so code building `op` records
  literally breaks (none in the repository; `make` is unchanged).

## Not done

- Typed error details, credential refresh, pagination, media, retries by
  idempotency, regional endpoints: Phases 2 and 3.
- odoc warnings of the generated docs not checked (`dev/doccheck`).
- Interface stability across spec updates (`dev/tools/api_diff`) not set
  up; `gen/update-spec.sh` only regenerates.

## For Phase 1: the mapping, as found on these three APIs

(Phase 1 addressed these: `phase1.md`.)

- **64-bit integers** are strings in Discovery (`type: string, format:
  int64`), and stay OCaml `string`s: Storage has 17 such members
  (`Object.size : string option`) and 95 such query parameters.
  `Jsont.int64_as_string` exists.
- **Formats** are ignored: `google-datetime`, `date-time`, `date`,
  `google-duration`, `google-fieldmask`, `byte` are strings.
- **Requiredness**: every member is an `option`. `annotations.required`
  (Storage: 14 members) is carried as `x-google-required-for`, unused.
  Required parameters are labelled arguments (`parameterOrder` first).
- **Enums**: `enumDescriptions` is carried (`x-google-enumDescriptions`),
  unused in docs. An inline enum is named after the first method using it:
  `Objects.list ?projection:Copy_projection.t`.
- **Types are per resource module**: `Policy` is defined in each of the 4
  Pub/Sub resources with IAM methods, Storage's `Google_rpc_status` in 6
  modules; values do not move between them. A shared types module per API
  is needed.
- **Schema names with `_`** lose what comes before it (Normalise's
  `strip_prefix` with an empty prefix): 2,339 of the 59,168 schema names
  of the 523 documents have one. Run on `videointelligence:v1`:
  `GoogleCloudVideointelligenceV1_AnnotateVideoRequest` becomes
  `Annotate_video_request`. The same names under other version prefixes
  (`..V1p2beta1_...`) would then get `_2` suffixes (from reading the code;
  not met there, since only types reachable from methods are generated).
- **Empty responses**: a method without `response` answers `unit` (11 in
  Storage); one returning the `Empty` schema returns an opaque `Empty.t`
  (`Jsont.json`), e.g. Pub/Sub's `topics.delete`.
- **Media**: uploads (simple, multipart, resumable) and downloads are not
  generated; the metadata-only `objects.insert` is, and is of little use
  without them.
- **Pages**: the items member varies (`items`, `topics`, ...).
- **Dropped**: the global parameters (`alt`, `fields`, `key`,
  `quotaUser`, `prettyPrint`, `userIp`, `uploadType`, `$.xgafv`, ...),
  which belong to client settings; `default` values; `pattern` on path
  parameters (Pub/Sub: `^projects/[^/]+/topics/[^/]+$`); `flatPath`
  (carried, could give resource-name builders).
- **Keywords**: Storage's `object` parameter is labelled `object_`.
- **Snapshot lag**: the pinned Storage document is revision 20261111; the
  live one (getRest) was 20261114.
- `Gcloud_runtime` depends on `Cloudflare_runtime` for the runners' error
  and credential types, until the runners are split out.

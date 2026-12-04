# Phase 3, first half: pages, long-running operations, errors (2026-12-02)

PLAN §3 Phase 3, items 1, 2 and 4 (errors and retries); media, endpoints
and streaming are the second half. Everything below was run unless it
says otherwise: offline tests (`test/io`, `test/test_runtime`,
`gen/test`) with Lwt (curl) and Eio, live checks (`checks/live_api`) with
both runners in project `<test-project>` (user
credentials), 2026-12-01/02.

## Result

| Item | State |
|---|---|
| Pages: query and body tokens, `fold_pages`, `all`, iterators | done; live (query: Pub/Sub, Secret Manager, Storage; body: Logging `entries.list`) |
| `pages.json`: the 77 unresolved, and 49 more | 43 filled; the others offer no helper (why, per method) |
| Standard operations: `wait`, backoff, deadline, cancel, errors | done; live: Storage `folders.rename` and `deleteRecursive` |
| Typed results from annotations (6.5 b, a as fallback) | done for the 12 committed APIs (`gen/annotations`, 5 files) |
| Compute's status operations | done; live since 2026-12-04 (`checks/compute`: global and zonal operations through `/wait`, `dev/notes/compute.md`); Cloud SQL, GKE, DNS, Deployment Manager noted |
| Typed error details, `RetryInfo`, `Retry-After`, idempotency | done; live 400/403/404/409 |
| Async | compiled, not run (as before) |

## All 523 documents

`dev/genall.sh` (now with `--annotations`) on the 523 documents of
2026-12-01: all generate and compile (13 min wall, 58 min CPU, nice;
`apigee_v1` and `businessprofileperformance_v1` generated and compiled
again after the last two generator fixes). In the 311 preferred versions:
2,418 paginated methods typed, 75 of them with the token in the body (of
the 78 such methods in these documents, 3 answer no next token);
2,913 operation methods: 2,396 standard (typed only in the 5 committed
APIs that have annotations; JSON elsewhere) and 517 Compute; 72
standard ones in 24 documents without a pollable `operations.get`
(`no_poll`).

## Pages

- **Type.** A paginated method returns `('r, 'i) Gcloud_runtime.Page.t op`:
  `{ response : 'r; items : 'i list; next_page_token : string option }`.
  `run` gives one page; `Gcloud_lwt.fold_pages`, `all`, `items`
  (`Lwt_seq.t`; Eio: `Seq.t`; Async: `Pipe.Reader.t`) follow the tokens.
  Not Cloudflare's `'item page` (items and `info.raw` JSON): Google's list
  responses carry more than items (Storage's `prefixes`, `unreachable`,
  BigQuery's `totalRows`), which stay typed in `response`. The helpers are
  the runners' own loops over `Gcloud_x.run`, not
  `Cloudflare_lwt.fold_pages`, so that pages get token refresh, the 401
  retry and Google's errors.
- **Token.** Where it goes is the operation's `paging`:
  `Gcloud_runtime.Page.query` (`cursor_param = Some "pageToken"`) or
  `Page.body` (`None`): the JSON body is encoded and its `pageToken`
  member set. No change to `Openapi_runtime.paging`.
- **Stops** on a missing or empty token. A token equal to the one just
  sent fails (`Error (Other (Unexpected _))`, "the next page token is the
  one just sent") rather than loop or stop silently.
- **Retries.** Page requests are retried as idempotent (they are reads,
  including the `POST` ones with the token in the body).
- **Generated code** reads the items and token members with typed
  accessors (`~items:(fun r -> r.M.topics ...)`), written by the driver
  (`gen/src/main.ml`, `custom_responses`) through a new generator hook
  (`Normalise.Custom_response`, below).
- **Rule fix.** The rule took the only array of a response even when it
  was a side list: Compute's 49 `aggregatedList`s (items in a map, by
  scope; only array `unreachables`) were "resolved" to `unreachables` in
  Phase 1. The side lists are now excluded first (case in `gen/test`).
- **`pages.json`** (preferred versions; 127 entries: Phase 1's 77, the
  49 `aggregatedList`s, and one token in bytes): `items` filled for 43 where the document decides
  (one list of results next to headers, warnings, deprecated twins:
  `storage.objects.list` → `items`, `calendar.events.list` → `items`,
  `monitoring.*.timeSeries.list` → `timeSeries`, discoveryengine and
  retail `search` → `results`, ...); a new `next` member for BigQuery's
  `tabledata.list` and `jobs.getQueryResults`, whose token is in
  `pageToken`. Left without helper (83): no token to send (12, e.g.
  `books.series.membership.get` takes `page_token`), no token answered
  (15: watch methods, single pages), items in a map (53, Compute's
  `aggregatedList`s), no array at all (1, `vmmigration`), two lists of
  equal standing (2: `fitness...dataPointChanges.list`,
  `tagmanager...folders.entities`), a token in bytes (1,
  `businessprofileperformance`: a `byte` member is decoded from base64
  and could not be sent back as received; case in `gen/test`). Items that
  are lists (apigee's `queryTabularStats` rows) are typed (case in
  `gen/test`).
- Committed APIs: 277 paginated methods typed (3 with the token in the
  body: IAM `permissions.queryTestablePermissions`,
  `roles.queryGrantableRoles`, Logging `entries.list`).

## Long-running operations

- **Type.** `'a Gcloud_runtime.Operation.t`, abstract: the operation as
  last seen (JSON), its result codec, and its API's poller. Accessors:
  `name`, `is_done`, `result : 'a t -> ('a, error) result option`,
  `error`, `metadata` (JSON) and `metadata_as`, `raw`, `with_result`
  (retype), `untyped`, `get` and `cancel` (the requests).
- **Pollers**, given by generated code:
  - `standard ~base_url ?name ~get ?cancel`: path templates from the root
    URL (`/v2/{+name}`, `/v2/{+name}:cancel`), whose variables are bound
    by matching the operation's name against `name` (default `{+name}`).
    The front end takes the API's `operations.get` whose path is
    `{+name}` (shortest when several resources have one) and the
    `operations.cancel` of the same resource; for a path of simple
    variables after the version (App Engine's
    `v1/apps/{appsId}/operations/{operationsId}`) the pattern is that path;
    a profile table gives Storage's
    (`projects/_/buckets/{bucket}/operations/{operationId}` →
    `/storage/v1/b/{bucket}/operations/{operationId}`), checked live.
  - `self_link`: done when `status` is `DONE`, polled at the `selfLink`'s
    path: `POST .../wait` for project operations (it answers when done or
    after about 2 minutes: requests get 150 s instead of the client's 60,
    and no sleep between them), `GET` for organization ones (no wait
    method). Its result is the operation itself.
  - `no_poll`: APIs without such an `operations.get` (Drive, Cloud
    Identity, Vision v1p*beta1, ...): `wait` fails with
    `Invalid_argument` unless the operation is already done.
- **`wait`** (`Gcloud_runtime.Helpers`, written once over the runners):
  checks `done` first; polls after 1 s, ×1.5 per poll, at most 20 s, with
  75–100 % jitter (`Operation.default_backoff`); deadline 3600 s by
  default (my choice; Python's `google-api-core` defaults were not
  checked) then `Operation_timeout`, after `operations.cancel` if
  `~cancel_on_timeout:true` and the API has it. Cancelling the Lwt promise
  or the Eio fiber stops polling, not the operation (tested).
- **Errors.** A standard operation's `error` (`google.rpc.Status`) is
  `Operation_failed { name; error }`, its gRPC code mapped to the HTTP
  status and canonical name of `google/rpc/code.proto` (9 → 400
  `FAILED_PRECONDITION`, 1 → 499 `CANCELLED`); details kept. Compute's
  `error.errors` with `httpErrorStatusCode`.
- **Typed results (6.5).** `gen/annotations/<api>.<version>.json`, made by
  `dev/tools/lro_annotations.py` from the study's `protos.json` and
  `match.json` (googleapis `fc38bc19`, no re-clone): by path match, else by
  name (`<Verb><Singular>`, same version first), else one hand-checked
  table entry (`storage.folders.deleteRecursive` →
  `StorageControl/DeleteFolderRecursive`, same custom verb). `response`
  is a schema of the document or `google.protobuf.Empty`; `null` with why.
  The front end resolves it to the schema's new name; a name not in the
  document is reported and left untyped (case in `gen/test`).
  - Committed APIs: 71 of 127 operation-starting methods typed (Run 19/19,
    Logging 21/21, Storage 7/9, Cloud Resource Manager 20/39, IAM 4/39;
    the others have no RPC with `operation_info` in googleapis);
    with the polling methods (`operations.get`, `wait`): 63 typed, 8 `unit`,
    75 JSON.
  - `iam:v1` is not in the study (its preferred version is v2): its 4
    come from `google.iam.v1beta.WorkloadIdentityPools` by name.
  - Storage's come from `google.storage.control.v2` (another API). Live,
    `folders.rename`'s response is a `google.storage.control.v2.Folder`,
    decoded with the JSON API's `Folder`: it decodes (all members
    optional, unknown ones skipped), but its `name` is the full resource
    name (`projects/_/buckets/B/folders/two/`) where the JSON API's
    `Folder.name` is `two/`.
- **Compute** (`Profile_google.status_operations`): 518 methods return
  `Operation.t Gcloud_runtime.Operation.t`. Offline against a fake
  (PENDING, RUNNING, DONE through `/wait`; a failure with
  `QUOTA_EXCEEDED` and 403). For later, from the documents: Cloud SQL
  (`status` DONE, `GET selfLink`, `error.errors`), GKE (`status` DONE,
  `selfLink`, errors in `error` and `statusMessage`), DNS (`status`
  `done`, `managedZoneOperations.get`, no `selfLink`), Deployment Manager
  (as Compute, without wait).

## Errors and retries

- `Gcloud_runtime.Details`: `ErrorInfo`, `RetryInfo` (seconds),
  `QuotaFailure`, `BadRequest` (field violations, with their
  `LocalizedMessage`), `PreconditionFailure`, `Help`, `LocalizedMessage`,
  `ResourceInfo`, `RequestInfo`, `DebugInfo`, `Other`; decoded leniently
  from `api_error.details`, by `@type`; accessors (`error_info`,
  `bad_request`, ...). `api_error` is unchanged.
- **Retries** stay in the runners (Cloudflare's loop): on transport
  errors, 408, 429 and 5xx, 2 retries; the delay is `Retry-After`, else a
  `RetryInfo` detail (`Retry.body_delay`, new), else backoff; a server
  delay above 60 s fails at once.
- **Idempotent** means, by HTTP method (RFC 9110): `GET`, `PUT`, `DELETE`.
  `POST` and `PATCH` are not retried at all (`Gcloud_runtime.retry_for`
  gives them no retry): the runners retry transport errors and timeouts
  whatever the status policy, and a timed-out `POST` may have been
  executed. `run ~idempotent:true` overrides (reads by `POST`:
  `:batchGet`, `:testIamPermissions`; Pub/Sub's `acknowledge`). Pages and
  operation polls and cancels are sent as idempotent. A retried `DELETE`
  can answer 404 after a first attempt that succeeded: not handled.
- **Storage preconditions** (noted, not solved): Storage documents
  "conditionally idempotent" calls (`PATCH`/`POST` with
  `ifMetagenerationMatch`, `objects.insert` with `ifGenerationMatch`),
  safe to retry when the precondition is set; the method alone does not
  say it. A per-call `~idempotent:true` is the workaround; a Storage layer
  (Phase 4) could decide from the parameters.

## Live checks (`checks/live_api`, both runners)

Each run creates 3 topics, a subscription, a secret (2 versions), 2
buckets (soft delete off, one with hierarchical namespace) and a folder,
names them `gcloud-ocaml-check-RUNNER-RANDOM`, and deletes them at the end,
also on failure. Lwt and Eio: 0 failures (2026-12-02); about 75 s each.

- Pub/Sub: publish 3 messages of binary data (`byte`, base64), pull and
  acknowledge them, bytes intact; `topics.list ~page_size:1`: 3 pages;
  `all ~page_size:2`; the iterator's first 2 items.
- Secret Manager: 2 versions (9 and 300 bytes, all byte values) read back
  equal, `dataCrc32c` (int64 as a string) decoded; `versions.list
  ~page_size:1`.
- Storage: `buckets.list ~max_results:1 ~prefix`: 2 buckets in 2 pages;
  a label patched; `folders.rename` (done at once) and
  `folders.deleteRecursive` (polled through
  `buckets.operations.get` with the name pattern).
- Logging (enabled by default; read only): `entries.list ~page_size:2`
  (token in the body), first 5 items of the audit log, 3 pages.
- Errors: Pub/Sub 404 and 409 (`NOT_FOUND`, `ALREADY_EXISTS`, no
  details); Pub/Sub and Secret Manager 400 without details; Secret
  Manager 400 with `BadRequest` (`secret.ttl` = `"bogus"`: durations are
  strings, PLAN 6.7); Storage 404 and 409 in the older form (`errors[]`
  reasons `notFound`, `conflict`); Cloud Resource Manager (disabled) 403
  `PERMISSION_DENIED` with `ErrorInfo` `SERVICE_DISABLED` (metadata
  `service`, `consumer`, `activationUrl`, `serviceTitle`,
  `containerInfo`), `LocalizedMessage` and `Help`.
- **Shapes**: responses fetched as JSON, decoded with the generated codec,
  encoded back and compared: a topic, a subscription, a page of topics, a
  secret, a secret version, an access response, a bucket (full
  projection), a folder, a Storage operation, a page of log entries: no
  member missing from the schemas, no value read back otherwise (int64
  strings, enums, bytes).
- One Eio run stalled for a few minutes during cleanup (deleting the
  secret), without log; it finished with 0 failures. Not reproduced: the
  next run, with `CLOUDFLARE_LOG=info`, took 77 s with no retry. Cause
  unknown; to watch.

### Cloud Run (added 2026-12-02, after the presence rule)

Run enabled by the user. `run ()` in `checks/live_api`, both runners, 0
failures: a service `gcloud-ocaml-check-RUNNER-RANDOM` in `europe-west1`
from `us-docker.pkg.dev/cloudrun/container/hello`, revision
`maxInstanceCount` 1, no IAM change, its URL never called.

- **Typed operations, first outside Storage.** `services.create`,
  `patch` and `delete` return `Service.t Operation.t` (annotation:
  `google.cloud.run.v2.Services/CreateService`, by path). Live: running,
  the operation has no `response` and its `metadata` is
  `type.googleapis.com/google.cloud.run.v2.Service`; done, `response` is
  `type.googleapis.com/google.cloud.run.v2.Service` too, decoded as
  `Service.t` (name, generation 1, terminal condition
  `CONDITION_SUCCEEDED`). The annotation's `metadata` (Service) is right.
  `delete`'s result is the deleted service.
- **`services.list ~page_size:1`:** one page (one service in the region),
  ours in it.
- **`patch`:** sending back the service as read with one member changed,
  without `updateMask`, works (output-only members and `etag` are
  accepted). Without `updateMask`, a `description` set to `""` (so not
  sent) is cleared: the update replaces the service, omitted is the zero.
  With `updateMask=description` and the body `{}`, `description` is
  cleared and the rest (template, scaling) kept. A second patch built from
  a stale read fails with 409 `ABORTED` (etag): read again first.
- **Presence:** a new service's JSON has no `labels`, `annotations`,
  `client`, `clientVersion`, `customAudiences`, `defaultUriDisabled`,
  `iapEnabled`, `invokerIamDisabled`, `reconciling`, `satisfiesPzs`; they
  decode as zero; no zero is sent (decoded and encoded back: no member
  lost). Members present: `name`, `description`, `uid`, `generation`,
  `createTime`, `updateTime`, `creator`, `lastModifier`, `ingress`,
  `launchStage`, `template`, `traffic`, `scaling`, `urls`,
  `observedGeneration`, `terminalCondition`, `conditions`,
  `latestReadyRevision`, `latestCreatedRevision`, `trafficStatuses`, `uri`,
  `etag`.
- No mismatch between the generated types and the responses.
- Leftovers: none (listed after the cleanup, with the other resources).

### Mismatches between generated code and real responses

- None in the shapes above (all members optional, as Phase 1 left them,
  so wrong optionality cannot show; enums seen: `ACTIVE`, `ENABLED`,
  `STANDARD`, all known).
- Storage operation results typed from another API's protos (above).
- Durations as strings let invalid values reach the API (400).

## Bugs found and fixed

- Generator: side arrays taken as items (above).
- Generator: poll templates lost `+` (`/v2/{name}`): fixed before
  generation.
- Runtime: a template variable followed by a custom verb
  (`{+name}:cancel`) was not expanded (found by `test/io`).

## Changes in the Cloudflare worktree (`gcloud-support`, uncommitted)

| File | Why |
|---|---|
| `gen/src/normalise.ml`, `emit.ml` | `Custom_response { custom_ty; custom_args; custom_named }`: a response whose type and `make` arguments a driver writes (Google's pages and operations). |
| `runtime/cloudflare_runtime.ml`, `.mli` | `Retry.t.body_delay` (and `make ?body_delay`, `decode ?body_delay`): a delay read from an error body when there is no `Retry-After`. |
| `runtime/{lwt,eio,async}/*.ml`, `.mli` | the field in their `retry` record; passed to `Retry.decode`. |
| `runtime/lwt/cloudflare_lwt.ml`, `.mli` | `sleep`, `now` (the backend's). |
| `runtime/eio/cloudflare_eio.ml`, `.mli` | `now`, `sleep` of a connection context's clock. |

Cloudflare's `api/` regenerates byte for byte (generated in-tree to
`_api.new`, formatted as `gen/gen-api.sh` does, `diff -r` empty); `dune
build ./gen ./runtime ./test ./api` and `dune runtest --force ./gen
./test` pass (with `DUNE_BUILD_DIR=_build_gen`). User-visible: a record
`Retry.t` built literally (not with `make` or `with`) breaks.

## Not done

- Media, endpoints, server streaming (Phase 3, second half).
- Cloud SQL, GKE, DNS, Deployment Manager operations (noted above).
- Aggregated lists (items in a map) have no paging helper.
- ~~A live operation with a typed non-Storage result~~: done with Run
  (above, 2026-12-02).
- Metadata of operations is not typed (JSON; `metadata_as`).

# The proto3 presence rule, implemented (2026-12-02)

PLAN 6.6 (decided), from the study in `presence.md`. Everything below was
run unless it says otherwise.

## Result

- A member of a Discovery schema matched to a field of a hand-written
  proto (`gen/annotations/<api>.<version>.json`, section `presence`) whose
  class is plain scalar, plain enum, repeated or map is a plain OCaml
  field. Absent or `null` decodes as the zero value (`""`, `0`, `0L`,
  `false`, `[]`, an empty map, the enum's first constructor); the zero is
  not sent; `make` takes it as an optional argument defaulting to the zero.
- Every other member stays `option`: `optional`, message and `oneof`
  members (wrappers and Timestamp/Duration/FieldMask/Struct-like types
  among them: they are messages), unmatched members, members whose
  annotation does not fit the Discovery document (below), and all members
  of the APIs in `Profile_google.presence_excluded` (Storage, Compute,
  BigQuery, Cloud SQL, GKE) or without an annotation file.
- Live (`checks/live_api`, Lwt and Eio, 0 failures each): Pub/Sub, Secret
  Manager, Logging (read only) and Cloud Run omit zero-valued plain members
  and accept requests without them. No API excluded.

## Coverage

Committed (`gen/apis`, 12 API versions): 7 annotated.

| API | Members | Matched | Plain | Kept `option` |
|---|---:|---:|---:|---:|
| pubsub v1 | 213 | 213 | 149 | 64 |
| secretmanager v1 | 110 | 110 | 71 | 39 |
| run v2 | 818 | 743 | 532 | 286 |
| iam v1 | 299 | 115 | 99 | 200 |
| iamcredentials v1 | 24 | 17 | 15 | 9 |
| cloudresourcemanager v3 | 189 | 118 | 95 | 94 |
| logging v2 | 388 | 290 | 224 | 164 |
| **7 annotated** | 2,041 | 1,606 | 1,185 (58%) | 856 |
| storage, compute, bigquery (excluded) | 6,742 | | 0 | 6,742 |
| discovery, sts (no protos) | 125 | | 0 | 125 |
| **12 committed** | 8,908 | | 1,185 (13%) | 7,723 |

Members: the top-level members of the document's schemas (the generator's
count; inline objects lifted into schemas of their own are not matched and
stay `option`). The matched and plain counts are the study's exactly
(`presence.md` §1, §2), and so is every shape check (0 mismatches).

Scratch (`gcloud-scratch/presence/ann311`, not committed), the 311
preferred versions:

- **Annotated: 163.** Not: 140 without a proto service for the
  document's host and version (Workspace and older APIs, `www.googleapis.com`
  roots...), 5 REST-first, 3 where no schema matched (agentidentitycredentials,
  apigateway, videointelligence).
- **Members:** 102,666 in the 311; 57,707 in the 163 annotated, 44,420
  matched (77%), **30,279 plain** (29% of all members, 52% of the
  annotated APIs' members); 1 pair dropped by the shape check
  (securitycenter). Largest: aiplatform 1,979 of 5,334, discoveryengine
  1,752 of 3,517, dialogflow v3 1,521 of 2,306, securitycenter 961 of
  1,499, oracledatabase 959 of 1,182, dataplex 718 of 1,108.
- All 523 documents generate with these annotations (iam v1's included)
  and compile: 523 generated, 0 failed (`.cma` and `.cmxa`), no `presence
  not applied`. Run with a parallel copy of `dev/genall.sh`
  (`gcloud-scratch/presence/scripts/genall_par.sh`: generation 12 at a
  time, `runtime/` and `dune-project` copied before the package split);
  about 1 h 40 min wall on a machine loaded by other work. `dev/genall.sh`
  itself (now with `ANNOTATIONS=DIR`) was run after the split on 3
  documents (pubsub annotated, storage excluded, discovery without
  protos): 3 generated, 0 failed.
- Not checked live beyond the 7 committed; some are Workspace APIs with
  protos (chat v1, drivelabels v2, health v4), presumably the same
  proto3 servers.

## Annotations

`dev/tools/presence_annotations.py` (documented in its header), from a
googleapis checkout and protoc (`grpcio-tools`), adds or replaces the
`presence` section of each file and keeps the others
(`dev/tools/annotations_file.py`, also used now by `lro_annotations.py`,
whose output is unchanged).

```sh
cd /home/jerome/tmp/gcloud-scratch/presence
pip install --target pylib grpcio-tools          # protoc and protobuf, 1.86.0 / 7.36.2
git init clones/cur && git -C clones/cur fetch --depth 1 \
  https://github.com/googleapis/googleapis fc38bc195c0db21fbf363f2b6d824b191e7496d1 \
  && git -C clones/cur checkout FETCH_HEAD
python3 -I ~/tmp/gcloud/dev/tools/presence_annotations.py pylib clones/cur \
  ~/tmp/gcloud/gen/spec ~/tmp/gcloud/gen/apis ~/tmp/gcloud/gen/annotations
```

About 1 s for the 12 committed versions, 2 min 20 s for the 311.

- **Which protos.** The packages at the document's version having a
  service whose `google.api.default_host` is the document's host, with
  their subpackages (aiplatform's `v1.schema.*`), plus the mixins
  (`google.iam.v1`, `google.cloud.location`, `google.longrunning`), the
  packages named by Discovery's schema prefixes (`GoogleDevtoolsCloudbuildV1`
  for Run) and one table entry (Logging embeds App Engine's `RequestLog`).
  This replaces the study's hand-written table of 13 APIs and gives the
  same matches on them. Not annotated: the REST-first APIs (a list in the
  tool, the same as the profile's) and protos made from Discovery
  (Compute's `disco-to-proto3-converter` header: the only ones).
- **Matching:** as the study (`presence.md`, "Matching"), with its shape
  check on every pair; a pair failing it is left unmatched.
- **Per member:** `class` (`scalar`, `enum`, `repeated`, `map`,
  `optional`, `message`, `oneof`), `oneof` (the group's name, for the next
  annotation: unions), `wkt` (`Timestamp`, `Duration`, `FieldMask`,
  `Struct`, `Value`, `ListValue`, `Any`, `Empty`) or `wrapper`
  (`BoolValue`, ...), and for an enum its value 0 (`zero`). Per schema:
  the proto message, and the names of the members not matched
  (`unmatched`, for the stability guard). Per file: the googleapis commit
  and the API's packages. One member per line, so that diffs read.

```json
"Topic": {
  "message": "google.pubsub.v1.Topic",
  "members": {
    "kmsKeyName": {"class": "scalar"},
    "messageRetentionDuration": {"class": "message", "wkt": "Duration"},
    "state": {"class": "enum", "zero": "STATE_UNSPECIFIED"},
    ...
```

## Generator

- **Front end** (`gen/src/discovery.ml`, `mark_plain`): a plain member
  gets `"x-zero-default": true` if its Discovery shape fits its class
  (`array` for repeated, `additionalProperties` for map, a scalar type
  without `enum` for scalar, a `string` enum for enum) and, for an enum,
  Discovery lists the proto's value 0 first and has at least two values (a
  one-value enum is generated as a `string`, whose zero `""` is not the
  enum's). Otherwise it stays `option` and the generator reports
  `presence not applied SCHEMA.MEMBER: why`. The report ends with
  `N of M members plain`.
- **Vendored generator** (general, additive): `Normalise.field.absent`
  (`Zero` | `First_value constr`) from `x-zero-default`, for types that
  have a zero; `Emit` makes such a member plain, decoded with
  `lenient ZERO codec ~dec_absent:ZERO`, encoded with
  `~enc_omit:(fun v -> v = ZERO)`, and `make`'s argument `?(m = ZERO)`.
- **Docs:** the library's main module says what plain members mean (and
  the `fields` caveat) when it has any.
- **Pages:** the items and next-token members, now plain in the annotated
  APIs, are read as such (an empty token ends the pages, as before).

## Decisions

- **Enum zero.** Discovery lists the proto's value 0 first in every case
  met: the generator reports no `presence not applied` over the 523
documents, for 103 plain enums in the 7 committed APIs and 2,966 in the
311 (181 with a zero that is not `*_UNSPECIFIED`), and no one-value enum. So the zero
  is that first constructor, as generated already (`STATE_UNSPECIFIED`,
  `DEFAULT` for `LogEntry.severity`). The 26 enums with a meaningful zero
  (`presence.md` §3c) are treated alike: not sent when zero, which the
  server reads as that value (proto3 has no other reading), and a
  `DEFAULT` severity read back is `DEFAULT`, not `None`. Unknown values
  are `Other s` and sent back as `s` (`gen/test`).
- **Exclusions** (`Profile_google.presence_excluded`): the 5 REST-first
  APIs, as PLAN 6.6 says. No API added after the live checks.
- **Stability guard** (in the tool). When a file already has a `presence`
  section, a member whose class changes between plain and `option`
  (including unmatched to plain, plain to unmatched, scalar to optional,
  ...) changes its OCaml type: the tool prints it as `KEPT`, keeps the old
  entry, and exits with status 3, unless the change is accepted
  (`--accept all` or `--accept Schema.member,...`). Other changes (new
  members, one `option` class for another, oneof names) are written and
  printed as `changed`. So the generator only ever reads accepted classes.
  Checked on a doctored copy of `pubsub.v1.json` (name `optional` → kept;
  `messageStoragePolicy` plain → kept; `kmsKeyName` unmatched → kept;
  `tags` absent → added; then `--accept Topic.name,Topic.kmsKeyName`
  applied those two), and against googleapis `583137f1` (2026-12-02) on
  the 311: no change reported.
  Gap: the generator's own check (`mark_plain`) can turn a plain member
  back into an `option` when the Discovery document changes (its shape, or
  the order of an enum's values); only the generator's report shows it.

## Sending a zero

- **With `updateMask`** (705 of the 738 PATCH methods of the 164
  annotated API versions): a masked plain member at zero is not sent and
  is cleared. Live: Run `services.patch ~update_mask:"description"` with
  the body `{}` cleared `description` and kept the rest.
- **PATCH without `updateMask`**, annotated APIs: 29 of 738, and 4 with
  another mask (spanner `instances.patch` and `instancePartitions.patch`,
  `fieldMask` in the body; storagetransfer `transferJobs.patch`,
  `updateTransferJobFieldMask`; firestore `documents.patch`,
  `updateMask.fieldPaths`). In the committed set only Run's `jobs.patch`.
  (The study's 6 of 116, over its 9 APIs, are among these.)
  - Run, live: `services.patch` without its `updateMask` replaces the
    service: `description` set to `""` (so not sent) was cleared. Sending
    a zero and omitting it are the same there, so nothing is lost. `jobs.patch`
    is presumed to behave alike (same API; not run).
  - Elsewhere (AIP-134): no mask is an implied mask of the populated
    members, so a plain member cannot be set to zero by such a PATCH; this
    is proto3's own limit, shared by every client (Go's included). Not
    checked live.
  - List (none generated with a helper): advisorynotifications
    `updateSettings` (2), aiplatform `updateRagEngineConfig`,
    `ragCorpora.patch`, alertcenter `updateSettings`, alloydb
    `clusters.upgrade`, cloudchannel `*RepricingConfigs.patch` (2), css
    `labels.patch`, datalineage `config.patch` (3), dataplex
    `entryLinks.patch`, dataproc `sessionTemplates.patch`, developerconnect
    `insightsConfigs.patch`, discoveryengine (7: `updateCmekConfig`,
    `updateAclConfig`, `schemas.patch` ×2, `targetSites.patch` ×2,
    `cmekConfigs.patch`), drivelabels `updatePermissions` (2), health
    `dataPoints.patch`, netapp `executeOntapPatch`, orgpolicy
    `customConstraints.patch`, run `jobs.patch`, spanner `updateDdl`
    (not a resource update).

## Live (`checks/live_api`, 2026-12-02)

Both runners, project of the brief, resources `gcloud-ocaml-check-*`,
deleted; afterwards, a listing finds no topic, subscription, secret,
bucket or Run service with the prefix. The scenarios compile against the
new types (Pub/Sub, Secret Manager, Logging, Run).

- **Every response decoded and encoded back loses nothing** (a topic, a
  subscription, a page of topics, a secret, a version, an access, a page
  of log entries, the `_Default` log bucket, a Run service): a zero sent by
  the server would be dropped on encoding and flagged `ZERO SENT`. None.
- **Plain members at zero are absent and decode as zero:**
  - Pub/Sub topic: `kmsKeyName`, `labels`, `messageTransforms`,
    `satisfiesPzs`, `tags` (members present: `name` only);
  - subscription: `retainAckedMessages`, `enableMessageOrdering`,
    `filter`, `labels`, `detached`, `enableExactlyOnceDelivery`,
    `messageTransforms` (present: `name`, `topic`, `pushConfig`,
    `ackDeadlineSeconds`, `messageRetentionDuration`, `expirationPolicy`,
    `state`); `ackDeadlineSeconds` 10 and `topic` read as plain values;
  - Secret Manager secret: `annotations`, `topics`, `versionAliases`,
    `tags` (present: `name`, `replication`, `createTime`, `labels`,
    `etag`); version: `clientSpecifiedPayloadChecksum`;
  - Logging (read only): 2 audit entries without `trace`, `spanId`,
    `traceSampled`, `labels` decode to zero; `_Default` bucket: `locked`,
    `restrictedFields`, `indexConfigs` (present: `name`, `description`,
    `retentionDays`, `lifecycleState`);
  - Run service: `labels`, `annotations`, `client`, `clientVersion`,
    `customAudiences`, `defaultUriDisabled`, `iapEnabled`,
    `invokerIamDisabled`, `reconciling`, `satisfiesPzs` (`phase3.md`).
- **A required plain member at zero, not sent:** Pub/Sub
  `modifyAckDeadline` with `ackDeadlineSeconds` 0 sends
  `{"ackIds":[...]}`; accepted, and the 3 messages were redelivered.
- **Run:** typed create, patch and delete operations (`phase3.md`).

## Tests

`gen/test`: a schema `Presence` with a member of every class (scalars of
each JSON type, int64, bytes, an enum with `*_UNSPECIFIED`, one with a
meaningful zero, a list of enums, lists, a map, `optional`, a message, two
`oneof` members, a wrapper), one whose annotated zero is not Discovery's
first value, one whose annotation does not fit its shape, and one without
annotation (the last three stay `option`, the first two reported). Round
trips: `{}`, `null`s and zeros sent by a server decode as zero and encode
as `{}`; zeros of `option`s are kept; unknown enum values are `Other` and
sent back; `make ()` and `make` with zeros give `{}`.

## Changes in the Cloudflare worktree (`gcloud-support`, uncommitted)

| File | Why |
|---|---|
| `gen/src/normalise.ml` | `absent` (`Zero`, `First_value`) and `field.absent`, from `x-zero-default` on a property. |
| `gen/src/emit.ml` | such members: plain, decoded leniently as their zero, not sent at zero, defaulted in `make`; `field_mem`, `make_args` rewritten as matches, same output otherwise. |
| `doc/generator.md`, `doc/api/generator.mld` (its odoc copy) | `x-zero-default`. |

The other changes there (`runtime/{lwt,eio,async}`: `exchange`, for
media) are the media agent's.

Cloudflare's `api/` regenerates byte for byte (in-tree `_api.new`,
formatted as `gen/gen-api.sh` does, `diff -r` empty); `dune build ./gen
./runtime ./test ./api` and `dune runtest --force ./gen ./test` pass
(`DUNE_BUILD_DIR=_build_gen`).

## Not done

- Live checks of the other annotated APIs (the 156 of the scratch set
  beyond these 7), and of BigQuery, Cloud SQL, GKE, Compute as proto3
  servers (they stay excluded).
- A typed `update_mask` (PLAN 6.6, related).
- `oneof` groups as unions (the group names are recorded).

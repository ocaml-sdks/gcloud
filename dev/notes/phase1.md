# Phase 1: the generator, to every document (2026-12-01)

What was done of PLAN §3 Phase 1, the decisions, and what is left. Size
and compile time: `size.md`. Optionality (6.6): `optionality.md`.

## Result

- All 523 documents generate: 31,176 methods, none skipped. Not generated:
  107 media variants (77 in the 311 preferred versions), as in Phase 0: the
  metadata request of each is. Phase 0 skipped 320 more methods (request
  line shared with another method of the resource, e.g.
  `projects.locations.get` and `getProjectConfig`, both `GET v1/{+name}`).
- All 523 compile, the 311 preferred versions among them (scratch tree,
  dev profile: no error; times and sizes in `size.md`). `dev/genall.sh
  DOCS OUT [LIST]` generates and builds such a tree and lists the
  documents that fail, per stage.
- Committed: 12 API versions (`gen/apis`): discovery, storage, pubsub,
  compute v1, bigquery v2, secretmanager v1, run v2, iam v1,
  iamcredentials v1, sts v1, cloudresourcemanager v3, logging v2; 1,304
  files, 350,056 lines (formatted). `dune build`, `dune test --force` and
  both live checks pass; odoc: no warning in `api/` (41, all in
  `runtime/auth`, not mine).

## Layout of a generated library

```
Gcloud_pubsub_v1
  .Topic, .Subscription, ...      one module per schema (aliases)
  .Projects.Topics.create ...     one module per resource, nested
```

- **Schemas once per API**, at the library's top level
  (`Gcloud_storage_v1.Bucket`), shared by the resources: `Policy` is one
  type in Pub/Sub, not 4.
- **Compilation units**: the schemas are in units `Schemas_N` (hidden), by
  the set of resources using them (directly or not), at most 100 per unit,
  in dependency order; the main module aliases each schema, and odoc shows
  them there (`@canonical`). A program links the schemas of the resources
  it uses: `Firewalls.list` adds 0.27 MB to an executable, where one
  unit per 100 schemas in dependency order added 11 MB (`size.md`).
  Rejected:
  - one unit for all the schemas: with OCaml 5.4, a reference into a
    submodule of a unit costs typing time quadratic in its number of
    submodules (synthetic: 100 modules 0.01 s, 500 0.23 s, 2,000 2.55 s);
    each of Compute's 131 resource modules then took 5 s of typing per
    compilation (killed after 20 min);
  - one unit per schema: a compiler run costs about 0.15 s even on an
    empty file (here, under load), three per unit: 1,094 s of CPU for
    Compute's 2,248 schemas (73 s by chunks).
- **Resources** stay one unit each, nested by aliases (Phase 0). No
  drawback found: odoc resolves them, and with the types out of them they
  hold only functions and their parameters' enums.
- A schema named like a top-level resource gets `_schema`
  (`Storage.Buckets_schema`, the list of buckets; `Storage.Buckets` is the
  resource): 99 schemas in the preferred set.

## Names

- **Prefixes stripped** (`gen/src/discovery.ml`, `split_name`): a proto
  package before a version word (`GoogleCloudAiplatformV1Endpoint`:
  `Endpoint`), before `_` or `__` (`GoogleCloudMlV1__Job`: `Job`;
  `..._Measurement_Metric`: `MeasurementMetric`), or a versionless
  well-known package (`GoogleRpcStatus`: `Status`). 20,195 schemas renamed
  (9,480 in the preferred set). The `_` prefix loss of Phase 0 is gone:
  names reach the generator without `_`.
- **Collisions** (about 60 in the 523 documents, e.g. `GoogleIamV1Policy` and
  `Policy`, Compute's `HttpHealthCheck` and `HTTPHealthCheck`): the name
  goes to the schema without a prefix, then to the document's most common
  prefix, then alphabetically; the others keep what their prefix does not
  share (`Policy_google_iam_v1`, `Widget_v1beta1`), or get a number.
- **Inline enums and objects** become schemas named after where they are
  (`Bucket.lifecycle.rule[]`: `Bucket_lifecycle_rule_item`), after the
  real schemas have their names; no longer shared by identical JSON (which
  named them after whichever came first). 27,144 such types (9,885 in
  the preferred set).
- **Parameter enums** are local to their resource module, named after the
  parameter (`Objects.Projection`) if all its methods agree on the values,
  else after the method too (`Items.List_view`, `Items.Get_view`): no
  longer after the first method (`Copy_projection` in Phase 0).
- **Stability** over one month of specs (`dfa6b6ab`, 2026-11-01, against
  `57da9a3e`, the 12 committed APIs, `gcloud-gen --names` and
  `dev/tools/names_diff.py`): no schema renamed without
  a change of its own; one inline type renamed: run v2's `Build.status`
  enum, `Build_status` → `Build_status2`, because the new schema
  `GoogleCloudRunV2BuildStatus` takes `Build_status`. Inline types yield to
  real schemas, so a new schema can rename an existing inline type. To
  decide: accept (rare), or give inline types names no schema can take.
  secretmanager's `CloudSQLSingleUserCredentials` became
  `CloudSqlSingleUserCredentials` in the spec, same module name.
  Resource modules (`dev/tools/api_diff` of the Cloudflare project, on the
  `.mli` files other than `schemas_*`): one operation removed, Storage's
  `anywhereCaches.pause`, removed from the spec; no parameter enum or
  subresource renamed; 228 of 296 files changed in docs or members (the
  revision in each header, new members). Not seen this month, same kind
  as `Build_status2`: a new top-level resource renames the schema of its
  name (`Foo` to `Foo_schema`); a method whose enum parameter diverges
  from the others' renames the shared enum (`Projection` to
  `List_projection` and `Get_projection`).
- The units `Schemas_N` are numbered by the sets of resources using them:
  a new resource can renumber them. Hidden from users (the schemas are
  used through the main module's aliases), but a large diff in `api/`.

## Types

- **`int64`/`uint64`**: OCaml `int64`, read from a JSON string or number,
  written as a string; `uint64` above `Int64.max_int` is negative and
  written back unsigned (`Gcloud_runtime.uint64_to_string`). In query and
  path parameters too (`~min_size:9007199254740993L`).
- **`byte`**: a `string` of bytes, read in base64 or base64url (padded or
  not), written in base64.
- `google-datetime`, `google-duration`, `google-fieldmask`, `date-time`,
  `date`: still `string` (6.7 pending). The profile's `formats`
  (`gen/src/profile_google.ml`) maps a (type, format) to an OCaml type,
  codec and text form: giving them a type is one case there.
- **`Empty` responses**: `unit` (the response is not decoded), for the
  schema named `Empty` without members (google.protobuf.Empty). Other
  member-less responses stay as they are: a member added later would
  change a `unit` return type.
- **Enums**: `Other of string` (Phase 0 already), `enumDescriptions` on
  each constructor, `enumDeprecated` as **Deprecated.**; members and
  methods marked deprecated in docs (`@deprecated` on methods); deprecated
  parameters say so in their doc.

## Parameters

- **Global parameters** (`alt`, `fields`, `key`, `quotaUser`,
  `prettyPrint`, `$.xgafv`, `access_token`, `callback`, `upload_protocol`,
  `uploadType`): not arguments of operations (PLAN §2: client settings).
  `key` is `Gcloud_runtime.Api_key`; `fields` and `quotaUser` are for the
  runtime's client settings (Phase 3).
- `default` and `pattern` are in the docs of parameters and members
  ("Default: [NO_ACL]. Pattern: [^projects/[^/]+$].").

## Pagination (metadata only)

Each paginated method (it takes a `pageToken`, in the query or the request
body, or answers a `nextPageToken`) carries `x-google-pages` (items member,
token location), shown in its doc ("{b Pages:} the items are in
[topics]..."); nothing generated uses it yet.

- Preferred set: 2,502 paginated methods (PLAN's 2,499 counted methods
  with a `pageToken` parameter or member; this also counts those answering
  `nextPageToken`). The rule of the brief (the only array; of two, the one
  not `unreachable`) resolves 2,383; also ignoring `unreachables`,
  `unreachableLocations`, `failedLocations`, `failedLocation`: 2,425.
- The other 77 are in `gen/pages.json` (`items: null`, and why: 43 with
  several arrays, 17 without `nextPageToken`, 12 without a token to send, 5
  without an array...). Filling `items` resolves one (`--pages`).

## Docs

- Descriptions through Cloudflare's `Markdown_odoc`, with one Google quirk
  fixed in the front end: list items whose text starts on the next line
  (`- \n   To manage NEGs...`, Compute) were empty items.
- `dev/doccheck/doccheck.sh`: odoc on every description (and enum value
  description) of documents. Preferred set: 236,676 doc strings, 12
  warnings, 5 after the list fix (datastore, firestore, reseller,
  sqladmin: each a backslash ending a code span, `` `\` ``,
  `` `customerAuthToken\` ``; odoc has no escape for a backslash before
  the closing `]`, and `Markdown_odoc` writes `\\`, which odoc reads as
  `\` and an escaped `]`). None in the committed set; fixing it in
  `Markdown_odoc.code_span` may change Cloudflare's output (not tried).

## Generator changes (Cloudflare worktree, general hooks)

| File | Why |
|---|---|
| `gen/src/profile.ml` | `formats` (a scalar type for a type and format), `external_schema` (components defined in another module). |
| `gen/src/normalise.ml` | `Prim (Scalar _)`; enum values with docs and deprecation (`x-enum-descriptions`, `x-enum-deprecated`); `external_schema`. |
| `gen/src/emit.ml` | scalars; enum value docs; `generate ?header`; `canonical` (odoc's `@canonical` on definitions, and fallback docs referring to it). |
| `runtime/core/openapi_runtime.ml`, `.mli` | `int64_string`, `uint64_string`, `uint64_to_string`, `base64`, `base64_encode`. |

Cloudflare's `api/` regenerates identically with the final generator
(`gen/gen-api.sh` with `DUNE_BUILD_DIR`: `git status` shows only the
generator's sources), `dune build ./gen ./runtime ./test ./api` and `dune
runtest --force ./gen ./test` pass. `worker/` (which also uses the
generator library) not built. These changes are on top of `a734d639`; a
commit `ca05a5f6` ("hooks for Google's APIs (snapshot)") made by someone
else holds all but the last `emit.ml` change.

## Not done

- Option (c) of 6.6 (`optionality.md`), typed timestamps (6.7), LRO result
  types, `google.protobuf.Any`/`Struct` as more than JSON: Phase 1 items 4
  and 5 partly; `gen/overrides.json` (item 8).
- Pagination helpers and media: Phase 3.
- Not checked live: anything authenticated (Compute, Pub/Sub beyond the
  403).

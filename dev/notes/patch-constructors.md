# Patch constructors (2026-12-03)

PLAN 6.6's decision of 2026-12-03, implemented: the `PATCH` methods of
APIs with merge-patch semantics take a patch built by a generated
constructor of their body's schema; records for reading unchanged;
`Gcloud_runtime.with_nulls` kept. Why `with_nulls` came first and what was
rejected then: `generator-pass-2.md`, "PATCH bodies with null".

## Which methods

Discovery does not say which `PATCH` is a merge patch. The 523 documents
of the Discovery directory (snapshot of December 2026; in parentheses the
311 preferred versions):

| | `PATCH` | `PUT` |
|---|---:|---:|
| all | 2,537 (1,081) | 429 (238) |
| a `google-fieldmask` query parameter (`updateMask`) | 1,780 (857) | 10 (10) |
| a field-mask member in the request (Pub/Sub's `UpdateTopicRequest`) | 41 (33) | 2 (2) |
| no request body | 13 (1) | 4 (3) |
| a body, no mask | 703 (190) | 413 (223) |

PLAN's 875 "methods with `updateMask`" counted another way; here, 890
preferred `PATCH` methods take a mask (857 + 33; 855 of them a parameter
named `updateMask`), 902 with the `PUT`s.

The 703 without mask are not all merge patches: proto-backed full
replacements (Cloud Run's `jobs.patch`, `UpdateJob` without mask),
`HttpBody` bodies (Healthcare's FHIR, Firebase Data Connect), request
wrappers (Spanner's `updateDdl`, AlloyDB's `upgrade`, NetApp's
`executeOntapPatch`), Fitness's `datasets.patch` ("does not use patch
semantics"). "Supports patch semantics" in a description does not decide
either: OS Login says it of a masked update.

**Rule** (`Discovery.convert ~merge_patch`, `Profile_google.merge_patch`):
the API is in the profile's table (or `gcloud-gen --merge-patch`), the
method is `PATCH`, its request is a schema with members, and no field mask
says what to change (no `google-fieldmask` parameter, no such member in
the request). 580 methods in 24 documents (122 in 13 preferred); in the
committed set 63: Storage 8 (`buckets`, `objects`, their ACLs,
`managedFolders.update`, `anywhereCaches.update`, `rapidCaches.update`),
Compute 52, BigQuery 3 (`datasets`, `tables`, `models`).

The table, with the evidence:

| API | Evidence |
|---|---|
| `storage` | live (labels, lifecycle, `cacheControl`, metadata keys: below) |
| `bigquery` | live (labels, `defaultTableExpirationMs`: below); `tables.patch` says "patch semantics" |
| `compute` | `backendServices.patch`: "the JSON merge patch format and processing rules" |
| `sqladmin` | "This method supports patch semantics" |
| `admin`, `calendar`, `dfareporting`, `drive`, `groupssettings`, `licensing`, `reseller`, `siteVerification`, `tasks`, `walletobjects` | the same phrase, which in these Apiary-era APIs points at Google's "Patch semantics" (performance guides: "To delete a field, ... set it to null"; arrays replaced) |

Left out: Compute's 19 `PATCH` methods with `updateMask`
(`securityPolicies.patch`'s mask names the members "to be cleared",
`instanceSettings.patch`'s those "to be updated"): they keep their record.
DNS, Gmail, Deployment Manager and the other Apiary-era APIs: their
documents do not say it (`--merge-patch` adds an API). GKE (`container`,
REST-first in `presence_excluded`) has no `PATCH` method.

`PUT` (`update`) replaces the resource: a member left out and one sent
`null` are both cleared, so the record is the right body; none changes.

## What is generated

For each schema reachable from such a body through object members (not
through arrays or map values, sent whole): `type patch = private
Jsont.json`, `patch_jsont`, `patch` and `patch_of`, in the schema's module.
Storage:

```ocaml
module Bucket : sig
  type t = { ... }                                  (* unchanged *)
  type patch = private Jsont.json
  val patch_jsont : patch Jsont.t
  val patch :
    ?acl:Bucket_access_control.t list option ->
    ?autoclass:Bucket_autoclass.patch option ->
    ...
    ?labels:string option Gcloud_runtime.String_map.t option ->
    ?lifecycle:Bucket_lifecycle.patch option ->
    ?location:string option ->
    ...
    unit -> patch
  val patch_of : ?before:t -> t -> patch
end

val Buckets.patch :
  bucket:string -> ?if_metageneration_match:int64 -> ... ->
  body:Schemas_buckets.Bucket.patch -> unit ->
  Schemas_buckets.Bucket.t Gcloud_runtime.op
```

- **Arguments.** `?x:'a option`: left out, unchanged; `~x:None`, `null`;
  `~x:(Some v)`, set. Members marked `readOnly` are not arguments (Compute:
  839 arguments in 150 types; Storage marks none, so `id`, `etag`... are
  there, as in `make`).
- **Maps:** `?labels:string option String_map.t option`. Each argument
  stays `?x:'a option`, `'a` being the map with optional values: `Some
  (Some v)` sets an entry, `Some None` removes it, entries not named are
  unchanged; `~labels:None` removes the map; `Some String_map.empty`
  changes nothing. Two arguments (`?labels`, `?remove_labels`) would name
  each map twice and allow contradictions (a key set and removed, the map
  removed and an entry set). A map of objects takes records, sent whole
  (the server merges each into its entry); `patch_of` diffs them.
- **Nested objects** take their own patch, merged member by member.
  Replacing one: `X.patch_of v` sets what `v` has (a merge, as sending
  `v`); `X.patch_of ~before v` is exact (members gone are `null`). No
  generated "replace, every other member `null`": it would send `null` for
  members the server sets, which Discovery mostly does not mark.
- **Arrays** take the element records and are replaced whole (merge patch
  does not merge arrays).
- **Representation:** JSON, abstract outside the schema's unit, coercible
  for inspection (`(p :> Jsont.json)`). No codec per schema, and a nested
  patch is sent as it is, so the constructor is one line per member
  (`Gcloud_runtime.Patch.value "labels" codec labels`).
- **`patch_of ~before after`** is RFC 7396's patch generation on the two
  encoded records (`Gcloud_runtime.Patch.diff`): one line per schema, and
  right for any schema, recursive ones included. Its contract: `after` is
  a changed copy of `before` (a record built from scratch removes
  everything it lacks); members the decoding dropped are untouched.
  Equality is `Jsont.Json.equal` (numbers as floats, `Meta` ignored).
  Read-only members are left out, as `patch` leaves them out (review 2,
  finding 9), nested ones too: `Patch.diff ~omit:[ ... ]`, the module's
  read-only paths and those of its nested patch modules, a literal
  computed by the generator (`Normalise.read_only`, since openapi-gen
  `534cb70`; before, a public `patch_read_only` value per module, which
  did not go through the schema itself or one of its group of mutually
  recursive schemas: see the last section).
- **Methods:** the body's type is replaced, no variant beside it: a record
  is still sent as `patch_of r`, and nothing is released. Media variants
  take the patch as metadata (Drive's `files.update`, and in `gen/test`).
- `Gcloud_runtime.with_nulls` stays, for bodies the rule leaves as records.

## Where the code is

Since 2026-12-03 the constructors are openapi-gen's (its port of gcloud's,
`4bf4c75`, and `75cae67`, read-only members): `Profile.merge_patch`
selects the operations, `Normalise.patches` the schemas,
`Emit.patch_mli`/`patch_ml` write the items, `Openapi_runtime.Patch` is
the runtime (`Gcloud_runtime.Patch` through `Gcloud_runtime`'s include).
In gcloud:

- `Discovery.convert ~merge_patch`: the rule above, `extra.merge_patch`
  (the body schema) and `x-google-merge-patch` on the operation.
- `Profile_google.google.merge_patch`: the operations so marked.
- `main.ml`: `Shared.plan ~patch_roots` (the body schemas, from
  `extra.merge_patch`), `Emit.generate ~patches:shared.patched` for the
  resources' modules, and the media variants' bodies through
  `Emit.patch_body` (with `Emit.group_patches`, as `Emit.generate`).

Before, gcloud inserted the items into the text of the units
`Shared.emit_units` returned (before the `end` of each module), and gave
the methods a `Profile.scalar` body type `M.patch` (codec
`M.patch_jsont`); `Gcloud_runtime.Patch` was its own (the same code,
`diff ?omit` included).

Differences from gcloud's former output, measured on `api/`
(`gen/gen-api.sh`, the `.mli` and `.ml` files parsed and printed without
docs, compared with `main` at `c3ab2b8`):

- Signatures: each of the 227 patch modules (Storage 37, BigQuery 40,
  Compute 150) has `val patch_read_only : string list list`; nothing else
  (the 115 changed `.mli` files otherwise differ in docs only).
- Bodies: `patch` unchanged; `patch_of` leaves out the same paths in all
  227 modules (gcloud's static `~omit` lists against openapi-gen's
  `patch_read_only` evaluated: 58 non-empty, 15 with nested paths, 333
  paths). openapi-gen does not descend through the schema itself or a
  schema of its recursive group (gcloud descended until a schema
  repeated): no read-only member of `api/` is reached that way.
  `gen/test/patch` has one (`Pong.etag`, through `Ping`): it is now sent
  (gcloud's output left it out); the other bodies are unchanged.
- Docs: openapi-gen's (`patch` and `patch_of`); a method's "Merge
  patch" paragraph names its body's module as the code does
  (`Schemas_buckets.Bucket.patch`, not a link to
  `Gcloud_storage_v1.Bucket.patch`), after the OAuth scopes.
- A schema with a member named `self` and an array of itself made
  gcloud's output fail to compile (`Jsont.rec' self` shadowed): fine with
  openapi-gen's (`gen/test/patch`: a schema `Patch` with members `patch`,
  `self` and `jsont`).
- openapi-gen's other differences do not occur in Discovery documents:
  a map with nullable values (plain options; Discovery has no `null`
  type), and JSON bodies without `application/json` (sent with their own
  type; Discovery's are all `application/json`).

## Field masks: no derivation

A `patch` deriving `updateMask` from the arguments given
(`Topic.patch ?labels ...`, body and mask) was not done. Live, 2026-12-03
(`curl`, a secret and a topic `gcloud-ocaml-check-mask-*`, deleted):

- Secret Manager: `updateMask=labels.a` (body without labels, or with
  `labels.c` and `{"c":"3"}`): 400 `INVALID_ARGUMENT`; `updateMask=labels`
  replaces the whole map.
- Pub/Sub: `updateMask: "labels.a"`: 400, "'labels.a' is not a known Topic
  field. Note that field paths must be of the form 'push_config' rather
  than 'pushConfig'"; `labels` replaces the map. (A camel-case path,
  `messageRetentionDuration`, was accepted too, despite the message.)

So one map entry cannot be removed through a mask: `~labels:(Some m)`
would have to send the whole map, read first (a race), and "entries not
named are unchanged" would not hold. Besides: the mask is a parameter (855
preferred methods), a member of the request (33: Pub/Sub's three), or
Firestore's `updateMask.fieldPaths`; a method without mask means "everything" in some APIs and "what is set" in
others; and 890 signatures would change. Field-mask methods keep their
record and mask, which the presence rule documents (`doc/generated-api.md`).

On merge-patch methods the user's meaning is uniform (left out:
unchanged; `None`: removed; `Some v`: set) as far as the server honours
`null`. Live: Storage ignores `defaultEventBasedHold: null` (cleared with
`false`); BigQuery's `datasets.patch` ignores `null` for `description` and
`friendlyName` (`""` clears them, read back as `""`) and removes
`defaultTableExpirationMs` and labels. The generated docs say "some
servers clear a scalar with its zero value instead".

## Size

`api/` (formatted): 448,916 lines, 19.6 MB, then 458,179, 20.0 MB (+2.1%):
Storage +1,415 lines (37 patch types), BigQuery +1,497 (40), Compute
+6,351 (150; 248,601 to 254,952, +2.6%). Compute's library (dev profile,
load ~10): `.a` 21.6 MB to 22.3 MB, `.cma` 9.5 to 9.7, `.cmxs` 17.3 to
17.8, `.cmt` 17.0 to 17.6, `.cmti` 8.0 to 8.3 (+3%); build 27 s and 20 s
wall, under other load.

## Checks

- `gen/test/patch` (`--merge-patch` on a synthetic document): scalars, an
  enum, int64, a timestamp, a duration, any; maps of strings, int64 and
  objects (an entry removed beside one set, a key with a dot, the whole
  map, the empty map); arrays; an inline nested object and one nested in
  it, a schema of its own, a recursive one, two mutually recursive ones;
  `patch_of` (unchanged, changed, without `before`); a read-only member
  left out; the methods that keep a record (mask parameter, mask in the
  request, a map body, `PUT`); a media variant; `with_nulls` on a patch;
  a schema named `Patch` with members `patch`, `self`, `jsont`; read-only
  members nested and through mutual recursion (`patch_read_only`).
  Exact JSON bodies in `patch_test.expected`.
- All 523 documents generate (580 merge-patch methods, 1,761 patch types,
  in 24 documents); the 322 compiled before (311 preferred and the
  non-preferred with media methods) compile, and admin `directory_v1`,
  sqladmin `v1beta4` and compute `alpha` too: 17 of the 24 (not the 7
  other Compute versions).
- Live (`checks/live_api`, Lwt and Eio, `GCLOUD_CHECK_PARTS=storage,bigquery`):
  Storage, a bucket's label removed beside one set, `defaultEventBasedHold`
  and the lifecycle sent `null` (the lifecycle cleared, the hold kept),
  `patch_of` removing a label, an object's `cacheControl` and a metadata
  key removed; BigQuery, a dataset's label removed beside one set, its
  default expiration removed, `description` and `friendlyName` kept, then
  cleared with `""`. The Storage layer (`checks/services/storage`, Lwt and
  Eio): `Buckets.update` and `Objects.update` now build patches.
- Compute, offline only (the API is not enabled in the check project):
  `test/io` sends `firewalls.patch` (a member removed, an array, a nested
  patch, a map entry removed beside one set) and `securityPolicies.patch`
  (an `updateMask`: a record) through each runner to the fake.
- Documentary only, not run: Compute's, Cloud SQL's and the Apiary-era
  APIs' semantics; Storage's ACL, `managedFolders`, `anywhereCaches` and
  `rapidCaches` patches (the same front end as buckets and objects).
- Layers: BigQuery's, Pub/Sub's, Secret Manager's and Logging's update
  nothing by merge patch (Secret Manager's `update_labels` uses the mask):
  nothing to convert.

## Checks of the move to openapi-gen's constructors (2026-12-03)

Built against openapi-gen `a3214d6` (branch `patch-omit`, local, not yet
on GitHub; its own `dune build @runtest` passes on 5.4), every command
under a cgroup limit and a timeout:

- `gen/test/patch`: the JSON bodies of every former case unchanged; the
  interface excerpt differs by openapi-gen's docs and `patch_read_only`;
  new cases: the schema `Patch` (members `patch`, `self`, `jsont`), and
  `Pong.etag` through `Ping` (sent, see above).
- `gen/gen-api.sh` twice: the same tree; signatures as above.
- The 27 documents of the APIs of `Profile_google.merge_patch` generated
  with the former and the new generator: 580 merge-patch methods and
  1,761 patch types in 24 documents for both; the `.mli` files, docs
  dropped, differ only by 1,761 `val patch_read_only`; the read-only
  paths of `patch_of` the same in all 1,761 modules (486 non-empty, 121
  with nested paths). Compiled: the 18 of them that are not Compute, and
  compute `alpha` (Drive's `files.update_media` takes `File.patch`).
- OCaml 5.4, a fresh build directory, cache disabled: `@default
  @runtest` (46 test outputs), `@doc` (0 warnings), `@fmt`. OCaml 4.14
  (`4.14.2` switch, nothing installed): the 4.14 packages, `@install
  @runtest` (24 test outputs).
- Live (project of the check, user credentials): `checks/live_api` with
  `GCLOUD_CHECK_PARTS=storage,bigquery` and `checks/services/storage`,
  Lwt and Eio: 0 failures, all passed; no `gcloud-ocaml-check-*`
  resource left.

## openapi-gen 534cb70: read-only paths from the generator (2026-12-04)

openapi-gen `834216d` (pinned on branch `oneof-unions`) includes
`534cb70`: `Normalise.read_only` computes each patch module's read-only
paths, walking nested records until a definition repeats on the path;
`patch_of` passes them as a literal `~omit`; the 227 public
`patch_read_only` values are gone; `Patch.diff ~omit` also removes the
objects that dropping leaves empty (unless empty already in `after`).
`main.ml` passes `~read_only:shared.read_only` to `Emit.generate`, next
to `~patches` (`Shared.emit_units` takes it from the plan).

- `api/` (`gen/gen-api.sh`): 112 files, 227 modules (Storage 37,
  BigQuery 40, Compute 150): each `.mli` loses `val patch_read_only` and
  its doc, `patch_of`'s doc loses the link to it; each `.ml` loses
  `let patch_read_only` and `patch_of` takes the literal. Nothing else
  changed. The literal against the former value evaluated (the
  references to other modules followed; script in the oneof scratch
  directory, `omit_compare.py`): the same paths in all 227 modules (58
  non-empty, 15 with nested paths).
- `gen/test/patch`: the listing of `patch_read_only` goes (the values are
  gone); `Ping`/`Pong`: `pong.etag`, read-only, reached from `Widget`
  through the two mutually recursive schemas, is now left out, and so
  is `ping`, left empty: `Widget.patch_of` of two records differing by
  it gives `{}` (was `{"ping":{"pong":{"etag":"b"}}}`). `Widget.patch
  ~ping:(Some (Ping.patch_of p))` gives `{"ping":{}}` (was
  `{"ping":{"pong":{"etag":"b"}}}`): `Ping.patch_of` drops `pong.etag`
  and the emptied `pong`, and `patch` sends the empty patch it is given
  (a merge patch `{"ping":{}}` creates `ping` if absent; the same as
  passing any empty nested patch). `Pong.patch_of` alone: `{"n":2}`, as
  before. Every other body unchanged.

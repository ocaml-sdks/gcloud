# Proto `oneof` groups as unions (2026-12-03, done 2026-12-04)

Discovery has no notation for unions: a proto `oneof` is a set of sibling
optional members (Secret Manager's `Secret.expireTime` and `ttl`, `oneof
expiration`). `gen/annotations/` records, per member, class `oneof` and its
group (`dev/tools/presence_annotations.py`). This note measures the groups,
gives their representation as OCaml variants, and reports the rollout.
Phase A (2026-12-03) was a design and a prototype on a patched copy of
openapi-gen; the owner accepted the design and upstream took the patch
unchanged (openapi-gen `236c149`, pinned at `834216d`). Phase B
(2026-12-04, branch `oneof-unions`) is the rollout; section 6 is its
final state.

Summary:

- 1,575 groups (4,035 members) in the 143 annotated documents; **1,129 of
  two or more members (3,589)** are unions, 446 single-member groups stay
  options. Packaged (`gen/apis`): **113 unions (329 members) in 106 types of
  14 APIs**.
- A group is one record field named after it, `<group> option`, of a
  variant `<group>` declared with the record's type (`type t = {...} and
  expiration = Expire_time of Ptime.t | Ttl of Ptime.Span.t`). The JSON is
  unchanged.
- openapi-gen reads the member extensions `x-oneof` (and `x-oneof-null`);
  gcloud's front end (`Discovery.convert`) writes them from the
  annotations, for every annotated document (no switch).
- Decided by the owner: the design; several alternatives received, the
  first is kept. Assumed (recommended, not answered; section 5):
  single-member groups stay options; the Secret Manager layer keeps
  `?ttl ?expire_time`, exclusive; ordinary variants; `x-oneof-null`; the
  guard as proposed.

## 1. Measurements

Inputs: `gen/annotations` (googleapis `fc38bc19`); the Discovery documents
of `gen/spec` (the 20) and `gcloud-scratch/disc/docs` (the rest); the
protos at the same commit (`gcloud-scratch/study/out/protos.json`, the
light scanner of `proto-annotations.md`); the presence study's three
snapshots (`gcloud-scratch/presence/out/{old3,old,cur}.json.gz`, 13 APIs,
protoc). Tools: `dev/tools/oneof_measure.py`, `oneof_measure2.py`,
`oneof_stability.py` (headers say how to run them).

Counting: 164 annotation files have a `presence` section; 143 have `oneof`
members. **4,035** member annotations have class `oneof`. The "about 8,000"
of the brief is the number of occurrences of the word: each such line has
`"class": "oneof"` and `"oneof": NAME`, so the count is 8,434.

### Groups

| | All annotated (143 APIs) | Packaged (14 of 20 APIs) |
|---|---:|---:|
| Groups (members) | 1,575 (4,035) | 152 (368) |
| Size 1 | 446 | 39 |
| Size 2 / 3 / 4 / 5–9 / 10+ | 715 / 195 / 71 / 111 / 37 | 71 / 23 / 6 / 10 / 3 |
| Largest | 42 | 15 (Firestore `Value`) |
| **Unions (size ≥ 2), members** | **1,129, 3,589** | **113, 329** |
| Schemas with a union | 1,057 | 106 |

Packaged, unions per API (members): Firestore 20 (70), Monitoring 17 (56),
Datastore 15 (48), Run 13 (36), Artifact Registry 12 (29), Pub/Sub 8 (21),
Cloud KMS 6 (20), Logging 5 (12), Secret Manager 4 (8), Cloud Tasks 4 (8),
Cloud Functions 4 (10), Cloud Scheduler 3 (7), IAM 1 (2), Resource Manager 1
(2). Storage, Compute and BigQuery are excluded (REST-first, no
annotations). Discovery and STS have no protos. IAM Credentials has none.
These numbers are both measured from the annotations and counted by the
generator over the 20 (`gen/gen-api.sh`'s report, from openapi-gen's IR).

The tables below count the unions (size ≥ 2) only.

| Unions | All | Packaged |
|---|---:|---:|
| Output-only members (`readOnly` or "Output only.") | 168 | 6 |
| Groups all output-only / mixed | 42 / 10 | 2 / 0 |
| Groups with two alternatives of one OCaml type | 224 | 13 |
| Groups whose alternatives all have one type | 164 | 6 |
| WKT members (Timestamp, Duration, Any, Struct...) | 219 | 30 |
| Of which Any/Struct (JSON objects), ListValue (array) | 137 | 14 |
| Wrapper members (`BoolValue`...) | 3 | 0 |
| Enum members | 74 | 17 |
| int64 members | 35 | 6 |
| NullValue members (Firestore and Datastore `Value.nullValue`) | 3 | 2 |
| Repeated or map members (proto forbids them) | 0 | 0 |
| `Operation.result` (`error` / `response`) | 105 | 12 |
| Recursive (an alternative reaches its record) | 20 | 4 (Firestore, Datastore: `Value`, `Filter`) |
| In a request body (reachable) | 764 | 90 |
| In a field-mask method's body (reachable) | 392 | 40 |
| In a merge-patch body (reachable) | **0** | 0 |
| Response only | 242 | 15 |

- **Merge patch: 0.** No annotated API is in `Profile_google.merge_patch`:
  the merge-patch APIs are REST-first or Apiary-era without protos. Drive's
  and Storage's annotation files hold operations only. The interaction is
  tested on the synthetic document only (`gen/test/oneof`).
- **Partial groups.** Of the 1,575 groups, 1,572 have every proto
  alternative as an annotated Discovery member. 3 lack one:
  `alloydb OperationMetadata.request_specific`,
  `bigqueryconnection AwsProperties.authentication_method`,
  `cloudasset GcsDestination.object_uri`. Each has one member left, so all
  three stay options. No Discovery member of a proto group lacks the
  annotation (0). `dev/tools/oneof_lists.py` (phase B) found the same 3
  when it wrote the `oneofs` lists.
- **Synthetic oneofs are excluded.** The tool takes `oneof` only for
  `HasField('oneof_index') and not proto3_optional`, and classifies
  `optional` first. Checks:
  - no group name starts with `_`;
  - all 1,575 groups match a real oneof of the scanned protos, which list
    synthetic oneofs apart;
  - the 443 single-member groups are real one-field oneofs in the protos,
    not `optional` fields.
- **Names.** These sets are disjoint from each other and from the record's
  labels: group names, member names, the constructors made from member
  names, `t` and `patch`. Measured clashes:
  - Group named like another member: 0.
  - Group named like its own alternative: 0.
  - Two constructors equal in a group: 0.
  - Group name an OCaml keyword: 41 unions (`type` 39, `method`, `object`,
    `in`, `constraint`, `mod`, `match`; 4 packaged). Escaped as members
    are: `type_`.
  - Group name a predefined type, which the module's own code would
    shadow:
    - `result`: 127 unions (`Operation.result`);
    - `format`, `option`: 2 each.

    The type is escaped (`result_`) and the label kept (`result`).
  - Constructor `Error`: 118 (`Operation`). Kept: the generated code
    qualifies `Stdlib.Option`, and users write `Some (Error e)` against a
    known type.
  - Constructor `None`: driveactivity's `ConsolidationStrategy.none`.
    Escaped to `None_`.

### Stability (googleapis, 13 APIs, messages present in both snapshots)

| Window | Groups (old) | Alternative added | Of which to a size-1 group | Field moved into a group | Removed / renamed | New group over old fields |
|---|---:|---:|---:|---:|---:|---:|
| 2025-11-27 → 2026-11-26 | 195 | 12 | 6 (5 of 53 such groups) | 0 | 0 / 0 | 0 |
| 2023-11-30 → 2026-11-26 | 109 | 23 | 9 | 0 | 0 / 0 | 0 |

Packaged APIs among them:

- Pub/Sub `MessageTransform.transform` grew from `javascriptUdf` to three
  members in the year: `compression`, `aiInference`.
- Run `Condition.reasons` gained `instanceReason`, and Run gained
  `BinaryAuthorization.policy`, `Volume.nfs` and `Volume.gcs` over 3 years.

`presence.md` §4 counted no move into or out of a oneof in 3 years, and
this confirms it. A group grows at about 4% a year (larger groups) to 9%
(single-member groups: 5 of 53). Members never move into a group.

## 2. Design

### Shape

```ocaml
module Secret : sig
  type t = {
    ...
    etag : string;
    expiration : expiration option;
        (** At most one of [expireTime], [ttl] (group [expiration]): see {!type-expiration}. *)
    labels : string Gcloud_runtime.String_map.t;
    ...
  }

  and expiration =
    | Expire_time of Ptime.t  (** [expireTime]: Optional. Timestamp in UTC when ... *)
    | Ttl of Ptime.Span.t  (** [ttl]: Input only. The TTL for the Secret. *)

  val make : ... -> ?expiration:expiration -> ... -> unit -> t
end
```

- **One record field per group**, named after the group (`value_name`:
  `type` gives `type_`), placed where its first member was (Discovery's
  order), of type `<group> option`. `None` means no alternative.
- **An ordinary variant, declared with the record's type** (`and`), in the
  record's module, named after the group. The name is escaped with `_` if
  it is a keyword, `t`, `patch` or a predefined type (`result_`,
  `option_`, `format_`).
  - Declaring it with `and` keeps recursive alternatives working: Firestore
    `Value.Map_value` reaches `Value`, and `Node of t` is direct
    self-reference.
  - It also keeps them working in openapi-gen's `module rec` groups, whose
    types are the text before `let jsont`.
- **One constructor per member**, named after it (`Expire_time`, `Ttl`,
  `None_` for `none`), carrying the member's own type, what its field had
  without the `option`. A NullValue member is a constant constructor
  (`Null_value`). Each constructor's doc is the member's JSON name and doc.
- Members of no group, and groups of one member, are as today.

Alternatives rejected:

- **Polymorphic variants** (`` [ `Expire_time of Ptime.t | `Ttl of ...] ``).
  They need no qualification, but:
  - error messages are worse;
  - they give no gain in stability: a closed type grows as an ordinary one
    does, and an open one cannot be matched exhaustively;
  - a recursive alternative needs the type named anyway;
  - the generator has no polymorphic variants elsewhere: enums and
    untagged unions are ordinary variants.

  Type-directed disambiguation makes ordinary constructors work unqualified
  where the type is known: `Secret.make ~expiration:(Ttl d)`, `match
  s.expiration with Some (Ttl d)`, as in the adapted layer, tests and
  checks.
- **A module per group** (`Secret_expiration.t`, as enums are). It adds
  ~1,100 modules, 113 packaged. Their names can clash with schema, lifted
  and enum modules. A recursive group would have to join the `module rec`
  group. The type belongs to its record.
- **Keeping the members and adding a view** (`Secret.expiration : t ->
  expiration option`, `with_expiration`). This needs nothing upstream: gcloud
  can emit it in the library's main module. But the type still allows
  several, which is what the owner wants gone, and it doubles the surface.
  It is a fallback if upstream declines.
- **A text splice in gcloud's `main.ml`** (rewriting the emitted units'
  text, as the patch items once were before openapi-gen took them over).
  It would work at the pin, but it means rewriting the record type, its
  codec's constructor function, every member's `enc`, `make` and `patch`
  in generated text. That is the fragile pattern `patch-constructors.md`
  moved away from. It would only stand in until upstream acted.
- **A record of options with a smart constructor**: same objection.
- **A spec rewrite for openapi-gen's existing unions.** `oneOf`/`anyOf` are
  whole-value alternatives (a tag member, or the value's kind), and their
  `Untagged` form drops the sibling members and fails on "none". A group
  spans several JSON members of one object, which a schema rewrite cannot
  express. See `normalise.ml` `union_def`.
- **Single-member groups as unions** (443, 39 packaged). They would make
  growth a new constructor rather than a member leaving the record. But
  every read becomes `Some (Javascript_udf u)` for nothing expressed.
  Question 1.

### Decoding (exactly, `gen/test/oneof`)

Each member stays a `Jsont.Object.mem` with its codec as today (decoded as
an option: absent or `null` is `None`). The record's constructor function
computes the group as `List.find_map Fun.id [Option.map (fun v -> C1 v) m1;
...]`.

| Server sends | Result |
|---|---|
| none | `None` |
| one | `Some (C v)`; encoded back identically |
| a member set to `null` | absent (`{"expireTime":null,"ttl":"2s"}` is `Ttl 2s`) |
| one at its zero (`0`, `""`, `false`) | `Some (Max_retries 0)`, `Some (Gcs_uri "")`; sent back (oneof members have presence; unchanged from today's `Some 0`) |
| NullValue (`{"nullValue":null}`, or `"NULL_VALUE"`) | `Some Null_value`, encoded `{"nullValue":null}`. Today (checked with `main`'s codec of Firestore `Value.nullValue`, `Jsont.option Jsont.string`) this decodes to `None` and encodes as `{}`, losing the null of a Firestore or Datastore `Value`; the union fixes it |
| several (invalid) | the first in the members' order (Discovery's, alphabetical) is kept; the others are dropped and not sent back |
| an alternative not in the document (newer than it) | skipped by `skip_unknown`, as any unknown member today; the group is `None` if it was the only one |
| a member of the wrong type | the decoding error any member gives (unchanged) |

- **"Several" loses data, deliberately.** A proto3 server cannot produce it:
  a message holds one alternative, and protobuf's JSON parsers reject two
  (checked live in phase B: Secret Manager, Logging and Pub/Sub answer 400
  `INVALID_ARGUMENT`, "oneof field 'expiration' is already set. Cannot set
  'expireTime'", for a request with two).
  Failing would contradict "never fail because of the union". Keeping the
  extra values needs somewhere to put them, and the records keep no unknown
  members.
- **The unknown alternative is the existing loss.** The decoder cannot
  attribute an unknown member to a group, so a fallback constructor
  (`Other of Jsont.json`) could never be filled.

Encoding: the chosen alternative's member only. The others are omitted
(`enc_omit` on `None`).

### Interactions

- **Presence rule.** Alternatives are class `oneof`, already never plain,
  so none has `x-zero-default`. The generator also refuses a group with a
  required or plain member (`oneof_groups`), which leaves its members
  fields of their own. The presence and annotations work as before; the
  unions only regroup options.
- **`with_nulls`** works on JSON paths of members, and a group's members are
  still JSON members. Unchanged: `with_nulls ["ttl"]` sends `"ttl": null`.
- **Merge patches** (`X.patch`, `patch_of`, read-only omission). There is
  no annotated merge-patch API (0 groups), so this is only tested on the
  synthetic document.
  - `patch ?expiration:expiration option`:
    - omitted: unchanged;
    - `Some None`: every member `null`;
    - `Some (Some (Ttl d))`: `{"expireTime":null,"ttl":"3s"}`, the others
      removed as RFC 7396 needs for a group to hold one;
    - a NullValue alternative: `null` whether set or removed (unavoidable).
  - The chosen alternative is given whole, even a record that has its own
    patch type. It is merged by the server as any object in a merge patch.
  - Read-only alternatives are left out of `patch` (a read-only `c` only
    removes the others), and a group whose members are all read-only is
    left out entirely.
  - `patch_of` diffs the encoded JSON, so it needed nothing:
    `before:(Expire_time _)` to `Ttl` gives `{"ttl":"3s","expireTime":null}`.
    Its literal `~omit` (openapi-gen `534cb70`; formerly
    `patch_read_only`) lists the read-only alternatives by their JSON
    names.
- **Field masks** name JSON members (`updateMask=ttl,expireTime`), not
  groups. Nothing changes: the body is the record and sends one member. To
  switch alternatives in a masked update, the mask names the old and the
  new members, as with any client. A helper giving a group's member names
  for masks is possible later; not done.

### Partial groups, unannotated documents

- **Unannotated documents** (REST-first, no protos) are byte for byte as
  without unions: no member is marked.
- **Rule: a group is a union if at least two of its annotated members are
  in the document and, when the annotations list the group's proto
  alternatives (a schema's `"oneofs": {"expiration": ["expireTime",
  "ttl"]}`, proto order), all of them are.** The front end checks this
  (`mark_oneofs`); openapi-gen checks again that there are two members or
  more, none required or with `x-zero-default`.
  - So a partial group (Discovery lacks an alternative) stays members of
    their own, as without unions, whatever its size; `gen/test/oneof`'s
    `placement` (two members, a third listed) shows it.
  - The lists were added to the 164 annotation files (phase B) from the
    study's proto index at the annotations' googleapis commit
    (`dev/tools/oneof_lists.py`, which checks every annotated alternative
    against it): 1,575 groups, 3 partial (above), no change to `api/`.
    `presence_annotations.py` writes them when it runs (from protoc's
    descriptors; not run here: no protoc, no googleapis).
  - Without lists (a file the tool has not rewritten, users' own files),
    the size rule alone applies.

### Stability for users

- **An alternative added to a union** (12 a year over 195 groups) is a new
  constructor. It breaks exhaustive matches on that group (warning 8; an
  error in dune's dev profile) and nothing else. Today it is a new record
  member, which breaks record literals and nothing else (`make` users are
  unaffected either way).
- **A single-member group growing to two** (5 of 53 a year, e.g. Pub/Sub's
  `MessageTransform`) turns a member into a union. It breaks every use of
  that member, and is the costly case of the size-2 rule.
- **A member moving into a group** (0 in 3 years) would break its uses.
- **The guard** (phase B, `dev/tools/oneof_guard.py`, called by
  `presence_annotations.py` after its plainness guard). It computes each
  schema's unions before and after (the generator's rule, on the document
  being annotated) and:
  - reports as `KEPT` and exits 3 unless `--accept` (`all`, or
    `SCHEMA.GROUP`): a union formed, dissolved, losing an alternative, or
    an alternative moved between unions. The old entries of the group's
    members and its old `oneofs` list are kept (a member not annotated
    before becomes `unmatched`: an option, as before);
  - writes and reports as `changed` an alternative added to a union, if
    it was in no union before: compatible except for exhaustive matches,
    the policy of new record members.

  Tested on synthetic sections (`dev/tools/oneof_guard_test.py`, 18
  cases). Spec updates change unions too (a member removed from the
  document): `gcloud-gen --names` lists the unions and
  `dev/tools/names_diff.py`, run by `gen/update-spec.sh` (and so in
  `spec-update.yml`'s pull request), prints those formed, dissolved or
  changed.

### Where the code goes

**gcloud:**

- `Discovery.convert` (`mark_oneofs`): `x-oneof: GROUP` on each annotated
  alternative of a union (the rule above), and `x-oneof-null: true` on a
  NullValue member (Discovery `enum: ["NULL_VALUE"]`). Both pass through
  the key filter. The annotation's `oneof` and the schema's `oneofs` are
  read into `Discovery.presence`.
- Every annotated document (phase A had a list, `Profile_google.
  oneof_unions`, and `--oneof-unions`; gone): `gcloud-gen --dune-inc`
  gives users' APIs unions with the installed annotations.
- The report adds `, N oneof unions (M members)`, counted in openapi-gen's
  IR, and the groups marked if it did not take them all (never, so far).
- `--names` lists the unions (`+oneof` lines).

**openapi-gen** (`236c149`, gcloud's diff applied unchanged on `534cb70`;
`834216d` declares its `gen/test/oneof` as openapi-gen's):

- **Input.** On a property of an object schema, `"x-oneof": "<group>"`: at
  most one member of the group is present. `"x-oneof-null": true` means the
  member's value is `null` (protobuf's `NullValue`). This follows the style
  of `x-zero-default`. No `Profile` hook.
- **IR.** `Normalise.field.alternative = { group; label; type_name; constr;
  null }`; `oneof_groups` keeps groups of at least two members with none
  required or with `absent`; labels unique, type names escaped against
  keywords, `t`, `patch` and the predefined types, constructors
  capitalised member names (`None`, `Some` escaped).
- **Emit.** The group field and `and <type> = | C of ty` with docs; the
  record's constructor function (`List.find_map Fun.id [...]`); each member
  an option whose `enc` projects its constructor, a NullValue member
  through a `Jsont.any` codec (`null` or a string decode as present,
  `null` encoded); `make ?<label>:<type>`; `patch ?<label>:<type> option`,
  one `Patch.value` per writable member.

## 3. Phase A prototype (2026-12-03, superseded)

A patched copy of openapi-gen (a3214d6 plus the diff) stood in for
upstream; Secret Manager and Firestore were generated with unions, the
other 18 byte for byte; `gen/test/oneof` was gated on
`GCLOUD_ONEOF_STANDIN=1`. Its commits were rewritten for phase B (kept
locally as branch `oneof-unions-phase-a`). It measured the rollout below
in scratch: all 20 packaged APIs with unions compiled, 16 of the other
annotated documents compiled, and the layers' offline tests passed.

## 4. Decisions

The owner's answers to phase A's questions, relayed by openapi-gen's
maintainer (2026-12-04), and what is assumed:

| Question | Answer |
|---|---|
| `x-oneof` upstream | Accepted, in openapi-gen 0.1.0 (the diff, unchanged) |
| Several alternatives received | **Decided:** the first in the document's order is kept |
| Single-member groups (443; 39 packaged) | Assumed (recommended): options |
| Ordinary variants in the record's module | Assumed (recommended) |
| Secret Manager layer | Assumed (recommended): `?ttl ?expire_time`, both given is `Invalid_argument` |
| Guard | Assumed (recommended): keep back union changes, write additions (section 2) |
| `oneofs` lists | Done (section 2); needed for "partial groups stay as today" |
| `x-oneof-null` | Assumed (recommended): included (Firestore and Datastore `Value` nulls) |
| Timing | Before 0.1.0 (unreleased) |
| Every annotated document or a list | Every one, no switch (phase B's choice: on-demand generation gets them too) |

## 5. Rollout (phase B, 2026-12-04, branch `oneof-unions`)

Commits, from `main` (`7cba47f`):

1. `050631b`, `3b1a57d`: openapi-gen `236c149` pinned, adopting `534cb70`
   (read-only paths computed by the generator: `main.ml` passes
   `~read_only:shared.read_only`; the 227 public `patch_read_only` gone;
   `gen/test/patch`; docs). `dev/notes/patch-constructors.md`, last
   section, has the details and the checks.
2. `352d590`: the front end for every annotated document; `gen/test/oneof`
   (no longer gated); `gen/test`'s `Presence` annotates `expireTime` and
   `ttl` as messages (its time test sends both; phase A expected its output
   to change instead).
3. `098979a`: `api/` regenerated (twice, the same tree) and the layers,
   fakes, tests and checks adapted.
4. `ca28dd2`: the completeness rule (`oneofs`); `067a335`: unions in
   `--names` and `names_diff.py`; `4a5861f`: the `oneofs` lists, the guard
   and its test.
5. `a36ef97`: docs (guide section with a compiled example, `CHANGES.md`,
   PLAN 6.6, the Secret Manager guide); `b7c1f54`: `dev/genall.sh` fixed
   (its `public_name gcloud-api.<doc>` named a package that no longer
   exists); `b749201`: openapi-gen `834216d` pinned (`api/` unchanged).
6. This note, `dev/README.md`, `dev/RELEASE.md`, the measurement tools.

Public signatures (`.mli` of `api/`, counted from the diffs):

- `050631b`: `val patch_read_only` removed from 227 modules (Storage 37,
  BigQuery 40, Compute 150); `patch_of`'s doc changed. Nothing else.
- `098979a`: 106 record types of 14 APIs change; 329 members become 113
  group fields, each with a variant type; `make` (and `patch`, none here)
  arguments follow. Per API, types / unions / members: Artifact Registry
  11 / 12 / 29, Cloud Functions 4 / 4 / 10, Cloud KMS 4 / 6 / 20, Resource
  Manager 1 / 1 / 2, Cloud Scheduler 3 / 3 / 7, Cloud Tasks 4 / 4 / 8,
  Datastore 14 / 15 / 48, Firestore 19 / 20 / 70, IAM 1 / 1 / 2, Logging
  5 / 5 / 12, Monitoring 15 / 17 / 56, Pub/Sub 8 / 8 / 21, Run 13 / 13 /
  36, Secret Manager 4 / 4 / 8. The other 6 packaged APIs: unchanged.
- Layers (`services/`): no interface change but the Secret Manager doc of
  `create`. Implementation: Logging's `LogEntry.payload` (2 conversions),
  Pub/Sub's `PushConfig.wrapper` (1) and `SeekRequest.target` (2), Secret
  Manager's `Replication.replication` (2) and `Secret.expiration`. Fakes,
  tests: `fake_pubsub.ml`'s seek, one Pub/Sub scenario line, Secret
  Manager's scenarios (two new cases). `checks/live_api` (Secret Manager
  ×4, Logging ×1), `checks/services/secretmanager` (the expiration
  check). `doc/examples` and `examples/`: nothing beyond the new guide
  example. As phase A estimated.

Before and after (formatted `.mli`, docs cut):

```ocaml
(* Secret Manager Secret: before *)            (* after *)
expire_time : Ptime.t option;                  expiration : expiration option;
ttl : Ptime.Span.t option;                     and expiration =
                                                 | Expire_time of Ptime.t
                                                 | Ttl of Ptime.Span.t

(* Secret Manager Replication: before *)       (* after *)
type t = {                                     type t = { replication : replication option }
  automatic : Automatic.t option;              and replication =
  user_managed : User_managed.t option;          | Automatic of Automatic.t
}                                                | User_managed of User_managed.t

(* Firestore Value: before, 15 options *)      (* after *)
null_value : string option;  (* null lost *)   value_type : value_type option;
string_value : string option; ...              and value_type = ... | Null_value
                                                 | String_value of string | ...

(* Pub/Sub SeekRequest, PushConfig *)
snapshot : string option;                      target : target option;
time : Ptime.t option;                         and target = Snapshot of string | Time of Ptime.t
no_wrapper : No_wrapper.t option;              wrapper : wrapper option;
pubsub_wrapper : Pubsub_wrapper.t option;      and wrapper = No_wrapper of No_wrapper.t
                                                           | Pubsub_wrapper of Pubsub_wrapper.t
(* Logging LogEntry *)
json_payload, proto_payload, text_payload      payload : payload option; and payload =
                                                 Json_payload of ... | Proto_payload of ...
                                                 | Text_payload of string
(* Every Operation (12 packaged) *)
error : Status.t option;                       result : result_ option;
response : Jsont.json String_map.t option;     and result_ = Error of Status.t | Response of ...
```

## 6. Gates and live checks

Built on openapi-gen `834216d` (the vendored checkout and, for `-p`,
packages built from a clone of it at that commit and installed in a
prefix), code of `b749201`; every command under a cgroup limit
(`systemd-run`, 6 GB; 8 GB and `nice` for the all-documents run) and a
timeout. Memory below is `/usr/bin/time`'s largest single process, not the
cgroup's peak.

- OCaml 5.4, a fresh build directory, dune cache disabled: `@default
  @runtest` (47 test outputs; 74 s, 2,684 `ocamlopt` runs, largest process
  0.38 GB); `@doc`: 0 warnings; `@fmt`: clean; `opam lint`: all 30 files
  pass.
- `gen/gen-api.sh` twice (on `236c149`, then once more on `834216d`): the
  same tree; the report gives 113 unions (329 members) over the 20, as
  measured.
- Each package alone (`dune build -p P @install @runtest`, release
  profile, cache disabled), in dependency order, in a clean clone of the
  branch: the 30 packages on 5.4 (108 s); on the `4.14.2` switch the 4.14
  set (`gcloud`, `gcloud-gen`, the 20 API packages,
  `gcloud-auth-service-account`, `gcloud-lwt`, `gcloud-services`,
  `gcloud-services-lwt`: 26, 76 s). Nothing installed in either switch.
- All documents (`dev/genall.sh`, fixed here, without a list: every
  document generated and compiled, `.cma` and `.cmxa`): 523 of 523
  generated (31,176 methods, 0 skipped), **523 of 523 compiled**, 0
  failed; 13 min wall; largest process 3.7 GB. Unions: 1,129 (3,589
  members) in 136 documents, the measured numbers; no group marked but not
  taken by openapi-gen. Tree deleted (4.5 GB), logs kept.
- `python3 -I dev/tools/oneof_guard_test.py`: 18 of 18.

Live (project of the checks, application default credentials, binaries of
the fresh 5.4 build, Lwt and Eio):

- `checks/live_api`: 0 failures with each runner. Its Secret Manager part
  builds `Replication.replication` and a negative `Ttl` (refused, 400, as
  before); its Logging part writes a `Text_payload` entry.
- `checks/services/secretmanager`: 0 failures. "created, automatic
  replication, an expire time from the ttl": `create ~ttl` sends
  `{"ttl":...}` and the secret read back has `expiration = Some
  (Expire_time _)` and `replication = Some (Automatic _)`.
- `checks/services/pubsub`: 0 failures; `seek_to_snapshot` and
  `seek_to_time` send `SeekRequest.target` (`Snapshot`, `Time`), 200
  each.
- `checks/services/logging`: 0 failures; the text and the JSON entries
  written directly are read back through `LogEntry.payload` ("ok: the
  direct entry's members").
- `checks/services/storage` and `bigquery` (no unions): all passed.
- Raw JSON (`dev/tools/oneof_live_raw.sh`, curl), what Google returns:
  - Secret Manager, `ttl` sent: the response and a later `get` have
    `expireTime`, never `ttl` (input only), and `replication: {automatic}`.
  - Two alternatives sent: 400 `INVALID_ARGUMENT` from Secret Manager
    (`ttl` and `expireTime`), Logging (`textPayload` and `jsonPayload`:
    "oneof field 'payload' is already set. Cannot set 'jsonPayload'") and
    Pub/Sub (`seek` with `time` and `snapshot`; `modifyPushConfig` with
    `noWrapper` and `pubsubWrapper`). Servers enforce the groups on input,
    so a request built from a union is never refused for that.
  - Pub/Sub push config with `noWrapper`: read back as `pushConfig:
    {noWrapper, pushEndpoint}` (one alternative; no message published).
  - Logging, an entry written with `textPayload`: not yet listed within
    30 s (ingestion delay); the service check above reads entries back.
  - Firestore: the API is disabled in the project (403
    `PERMISSION_DENIED`, "has not been used ... or it is disabled");
    Datastore: no `(default)` database (404). Not enabled or created:
    `Value.value_type`'s `Null_value` is checked offline only
    (`gen/test/oneof`'s `kind` group, the same codec).
- `gcloud-scratch/gen2/scripts/leftovers.sh`: nothing left.

## 7. For upstream, open points

- `Widget.patch ~ping:(Some (Ping.patch_of p))`, where `Ping.patch_of`
  dropped every member (a read-only one through `Pong`), sends
  `{"ping":{}}`: `patch` sends any nested patch it is given, empty or not,
  and a merge patch `{"ping":{}}` creates `ping` if absent.
  `Patch.diff ~omit` removes the objects it empties, `patch` does not
  (`gen/test/patch`). Harmless in `api/` (no read-only member reached
  through recursive schemas); for upstream to decide whether `patch`
  should drop empty nested patches.
- Method docs link `patch`/`patch_of` at their public path only when the
  front end gives `Emit.env ~canonical`; gcloud's groups give none (their
  modules have no `@canonical` paths), so `api/`'s method docs keep the
  code spans. Intended for now.
- The annotation tool's protoc part (writing `oneofs` from descriptors)
  has not run: no protoc or googleapis here. The next annotation run
  (`dev/notes/presence-impl.md`, at the same googleapis commit) should
  give the lists `oneof_lists.py` wrote: `git diff gen/annotations`
  empty is the check. `oneof_lists.py` read a light proto scanner's index
  (the study's `protos.json`), not protoc's descriptors.

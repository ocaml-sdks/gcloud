# Subsets: generating the methods a project calls (2026-12-05)

The packaging decision of 2026-12-05 ("generation-first, in 0.1.0"):
opam carries the core, the runners, the service layers and only the API
packages the layers depend on; every other API is generated in the user's
dune project by `gcloud-gen`, normally as a subset, the methods the user
calls and the schemas they reach. This note is that subset generation: how
it is selected, what it keeps, how the pruned document generates as the
whole one would, the one-module output, what it costs to compile, and what
was checked. The user's guide is `doc/generating.md`; the example
`examples/generate_subset`.

## What a user writes

```sh
gcloud-gen --list-methods --fetch compute v1      # the ids, to choose from
gcloud-gen --fetch compute v1 --methods compute.methods  # compute.v1.json, pruned
```

```dune
(rule
 (targets compute.ml compute.mli)
 (action
  (run gcloud-gen --methods %{dep:compute.methods} %{dep:compute.v1.json} -o compute)))

(library
 (name compute)
 (modules compute)
 (libraries gcloud.runtime jsont ptime))
```

Other forms: `gcloud-gen --methods FILE --prune OUT.json DOCUMENT` (a
local whole document pruned; `--source TEXT` records where it came from),
`gcloud-gen --methods FILE DOCUMENT -o [DIR/]NAME` (from a whole document
directly: the same module), `--methods` with `--dune-inc` or the
multi-file form (`DOCUMENT OUTDIR LIBRARY PUBLIC_NAME`), and `gcloud-gen
--fetch API VERSION [REV]` (the whole document; `gcloud-gen-fetch` is now
that, a three-line wrapper). Options may come anywhere on the command
line.

## Design

**Prune at the Discovery level.** `Subset.prune` (`gen/src/subset.ml`)
turns a whole Discovery document and a selection into a Discovery
document of its own; everything after it (the front end
`Discovery.convert`, openapi-gen's planning and emission) is unchanged.
`--methods` on a whole document prunes in memory, prints the pruned
document, reads it back and generates from that: generating from the
whole document with `--methods`, from the pruned document, and from the
pruned document with the same `--methods` are the same computation, so
their outputs are byte-identical by construction (and checked, below).
The pruned document is what a user commits: Discovery, so that
`gcloud-gen` and its annotations (keyed by method ids and schema names,
which pruning keeps) apply to it as to the whole one, and small (Compute's
four methods: 160 kB of 6.4 MB; 523 documents of the directory, ten
methods each: 44 MB of 172 MB).

**Selection** (`Subset.select`). A methods file has a method id per line,
with or without the API's prefix (`compute.instances.get`,
`instances.get`), `#` comments and blank lines; an id ending in `*`
selects the ids it starts, as text (`instances.*`, `instances.get*`
for `get`, `getIamPolicy`, ...), with or without the prefix. Every line
must match a method: each that does not is reported, `FILE:LINE: ENTRY
matches no method of API:VERSION`, with the nearest id or prefix by edit
distance when one is close (`did you mean projects.items.get?`), and, for
a pruned document, the hint that it lacks the method (`prune the whole one
again`). No method selected (an empty file) is an error too. Methods are
kept in the document's order whatever the file's.

**Closure: what is kept.**

- The methods selected.
- The poller's methods. A method answering a standard long-running
  operation (`google.longrunning.Operation`, `Discovery.is_standard_operation`)
  gets a poller, `Gcloud_runtime.Operation.standard ~get ~cancel`, whose
  arguments are the paths of the API's `operations.get` and of the
  `operations.cancel` of the same resource, as `Discovery.standard_poller`
  chooses them over the whole document. The generated code embeds these
  paths and does not call the methods' functions, but the choice is made
  from the document's methods: a pruned document without them would give
  no poller. So when a method selected answers such an operation, those
  two methods are added (`added ID: operations.get: polls the operations
  of METHOD`, printed and recorded in the document). Compute's own
  operations (`Discovery.Self_link`: polled at their `selfLink`) need
  nothing; neither do APIs without a standard operation.
- The schemas reached: every `$ref` in a kept method (request, response,
  parameters), then every `$ref` in a reached schema (members, items,
  `additionalProperties`, at any depth). The annotations add one root: the
  result type of each kept method answering a standard operation
  (`operation_info` in `gen/annotations`), when the document has it, as
  `Discovery.convert` would type the result. The metadata type of an
  operation is not used by the generated code and is not a root. Unions
  (`oneof` annotations), presence and streaming annotations need no
  schema of their own: they are about members of reached schemas and
  methods kept.
- The resources with a method kept or a subresource kept; top-level
  methods likewise. Everything else of the document (auth, endpoints,
  parameters, `baseUrl`, revision, ...) as it is.

**Names.** A type's name depends on the whole document: the schema names
(`Discovery.names`) are shortened against the other schemas and resources
(collisions, prefixes counted over the document), the schemas lifted from
inline objects are numbered in the document's order, and the enum types of
parameters are shared between methods or suffixed by their method. A
document with fewer schemas could give other names. The pruned document
records, in its member `x-gcloud-gen`, the names its own schemas would not
give: `schemaNames` (Discovery name to type name), `inlineNames` (by
location: `GoogleCloudNamesV1Thing.spec`, `Foo[]`, `Foo{}`) and
`parameterNames` (`"METHOD-ID PARAMETER"`), and `Discovery.convert` takes
them first (`Discovery.fixed_naming`, the `fixed` and `also` arguments of
`names`). `Subset.prune` finds them by iteration: generate the pruned
document's names, compare with the whole document's restricted to what is
kept, record the differences, again until none (at most ten rounds). It
starts from the input's own record, so a pruned document pruned again
keeps its names (the tests: `forms_again.json`). Of the 523 documents
with ten methods each, 28 need a record (19 with schema names, 7 with
inline names, 8 with parameter names); at most 45 entries (Vision's
`v1p1beta1` and `v1p2beta1`), then Web Security Scanner (8 or 9) and
People (5). A document without the member generates as before: the
packaged APIs' code is unchanged (`gen/gen-api.sh`).

**The pruned document.** Members in the document's own order (Google's
are sorted), written in a fixed layout (`Subset.to_string`: two spaces, a
member per line, Discovery's escapes), so that pruning the same document
gives the same bytes and a newer revision a diff of what changed. The
record, last: a `comment` saying what the document is, `source` (the URL
fetched, `--source`, or the input's), `added` (the poller's methods and
why), and the name maps when not empty. The revision is the document's
own `revision` member, kept; the snapshot is in the source URL.

**Fetching in OCaml.** `gcloud-gen --fetch API VERSION [REV]` runs `curl`
(`Sys.command`, `Filename.quote_command`), which Windows 10 and later and
macOS ship: no network library and no new opam dependency. The default
revision is that of `share/gcloud-gen/discovery-version`; `master` and
`live` (the Discovery service) as before. `--fetch` with `--methods`
writes the pruned document, with `--list-methods` prints the ids without
writing anything. A failed fetch (a 404 is an error, `curl -f`) leaves no
file; a page that is not JSON is `not a JSON document`. `gen/fetch.sh` is
now `exec gcloud-gen --fetch "$@"` (the `gcloud-gen` beside it, else the
one in `PATH`), so `gcloud-gen-fetch` keeps working and needs nothing but
`sh`.

**One module (`-o NAME`).** openapi-gen's emission is a list of units
(`Schemas_*`, a hundred schemas at most each), groups (a module per
resource), the endpoints module and the main module of aliases; the
multi-file driver writes each to a file and lets dune order them. Nothing
needs separate files. `Main.single_module` writes them into `NAME.ml` and
`NAME.mli`:

- Order: units sorted by the `U.` references each makes to the others
  (topologically; `Shared.emit_units` builds them class by class, not in
  dependency order across classes; chunks are cut only between recursive
  groups, so the graph is acyclic, and a cycle would be reported). Groups
  after the units, deepest first (a resource's module refers to its
  subresources' modules), then the endpoints module, then the main
  module's items (the aliases, `endpoints`, `endpoint`, `locations`).
- Names: units and groups are top-level modules named `Name__Unit`
  (`Compute__Instances`), which odoc hides, with the main module's
  aliases (`module Instances = Compute__Instances`) as the visible
  interface. The library's name for `[@canonical]` is the capitalised
  `NAME`, so `@canonical Compute.Instance` names the alias's real path
  and odoc is clean. Unit and group names are checked together for
  clashes (`Shared.fresh` keeps units apart from each other only).
- Wrapping: each unit's or group's emitted interface goes inside its
  `module X : sig ... end` whole, so its preamble doc comment is the
  signature's first item, not a comment on the previous module; the
  emitted `[@@@warning "-30"]` applies to the rest of the file, harmless.
  The `.mli` has the main module's doc, then the internal modules between
  `(**/**)` markers, then the aliases.
- Warnings: `[@@@ocaml.warning "-a"]` at the top of both files, so the
  library needs no flags in dune's development profile (the multi-file
  form's `(flags (:standard -w -a))` stays).
- Compile time: each unit and group is the body of a named generative
  functor applied once, `module X__make () = struct ... end [@@inline
  never]` then `module X = X__make ()`. Without it ocamlopt compiles the
  file's initialisation as one huge function, and its register allocator
  (graph colouring) is superlinear in its size: 500 Compute methods took
  48 s and 3.1 GB, 33 s of it in register allocation; with the functors,
  8.3 s and 0.9 GB (measurements below).

## What differs from the whole binding

For the methods kept, a subset's code is the whole binding's, with the
same names, except, by design:

- Merge-patch items (`type patch`, `patch`, `patch_jsont`, `patch_of`): a
  schema has them when a merge-patch method's body reaches it, in a subset
  only through the methods kept. Storage's ten evenly spaced methods: 56
  items of the whole binding not in the subset.
- A resource's module aliases the subresources kept, not all; a resource
  kept only for its subresources has no methods.
- Doc comments that mention other schemas ("Type of the `items` member of
  `Files_schema.t`") when those are not kept.
- Internally, the units' names (`Schemas_xxx`, a hash of their schemas)
  and the grouping of schemas into units; the one-module form's
  `Name__Unit` modules.

A one-module library is linked whole into a program (its modules are
initialised by the functor applications), where the multi-file library
links only the modules used.

## Measurements

The machine of `size.md` (i7-1165G7, 4 cores, 8 threads, 30 GB), OCaml
5.4.0, dune 3.24.0; load not recorded. Compute's subsets of K methods are
evenly spaced in its 1,025 (every 1025/K-th id).

The one module compiled alone (`ocamlopt`/`ocamlc -c`, development
profile's flags and `-g`, peak resident memory):

| Methods | Lines (`.ml` + `.mli`) | Generate | `.mli` | `.ml` native | `.ml` bytecode |
|---:|---:|---:|---:|---:|---:|
| 5 | 3,465 | 0.31 s | | 0.20 s, 47 MB | |
| 50 | 25,186 | 0.44 s | 0.12 s | 1.66 s, 197 MB | 0.51 s |
| 500 | 130,143 | 1.64 s | 0.54 s | 8.25 s, 882 MB | 2.66 s, 523 MB |
| 1,025 (all) | 197,197 | 2.25 s | | 13.0 s, 1.33 GB | 3.50 s, 728 MB |

A user's module referring to one method of it: 0.24 s (500), 0.32 s (all).
Before the functors, 500 methods: 48.1 s, 3.1 GB native; with `-linscan`
(the linear-scan allocator) instead, 9.1 s and 1.03 GB, but that is a flag
the user's dune file would need; an anonymous functor applied in place
(`module X = (functor () -> struct ... end) ()`) is beta-reduced by the
compiler and made it worse, 60.8 s and 2.7 GB.

Built by dune as a library (`compute.cmxa` and `compute.cma`, cache off,
the generation included), one module (`-o`) against `--dune-inc`'s files
(several modules), wall time, CPU (user + system) and the largest
process's peak memory:

| Methods | One module, `-j 1` | `-j 8` | Several, `-j 1` | `-j 8` |
|---:|---:|---:|---:|---:|
| 5 | 0.62 s, 95 MB | | 0.88 s | |
| 50 | 2.61 s, 195 MB | 1.99 s | 7.07 s (7.2 s CPU), 102 MB | 1.95 s |
| 500 | 13.8 s, 873 MB | 11.4 s | 32.6 s (32.8 s CPU), 111 MB | 11.3 s (61 s CPU) |
| 1,025 | 21.0 s, 1.31 GB | 30.7 s | 50.3 s (50.8 s CPU), 114 MB | 13.5 s (75 s CPU) |

One module does less work in all (one compilation instead of a few
hundred, each reading the others' interfaces) but cannot be spread over
cores; with `-j 8` its bytecode and native compilations run side by side,
which made the whole of Compute slower than with `-j 1` (both at 1.3 GB).
Where it stops being reasonable: up to a hundred or two methods it is the
better form (seconds, a few hundred MB); at 500 it takes about as long as
several modules with eight jobs but 0.9 GB per compiler, twice that when
dune runs both; a whole large API belongs in several modules
(`--dune-inc`, the documented form for whole APIs). `size.md` found one
unit for all of Compute's schemas killed after 20 minutes (before the
functors and with the schemas in one structure): with the functors, the
whole API as one module compiles in 13 s.

## Checks

**`gen/test/subset`** (`dune test`, also on OCaml 4.14): `--list-methods`;
the errors (an id with a near match, prefixes, an empty file, `--prune`
without `--methods`, a pruned document lacking a method, a bad `-o` name,
a document that is not JSON, a missing file); `forms.json`, the synthetic
document pruned to `forms.methods` (each form of entry; an operation and
its poller's two methods added; a server stream; pages, resolved and not;
media upload and download; the `apiVersion` header; a parameter enum
whose name needs the record), pruned again (`forms_again.json`, the same
bytes); its record; the one-module form from the whole document with
`--methods`, from `forms.json` (`pruned/`) and from `forms.json` with
`--methods` (`again/`): the same bytes (`diff` rules); the multi-file
subset against the whole binding (`compare.exe`); `names.json`, whose
subset needs a schema name, an inline name and a parameter name
recorded, against the whole binding with and without the record (without
it: 8 items differ, 4 are missing); the oneof document with the merge
patch kept and not (4 schemas without the patch items, in both files); `--dune-inc` with
`--methods`; requests built by the compiled one-module library (the
header, a stream decoded, a page and its next request, an operation, its
`get` and `cancel` requests and its result, media). `subset_example` is
compiled with dune's development flags and no `-w -a`.

**`dev/subset-check.sh`** (`gen/test/subset/compare.exe`): for each of
the 23 packaged APIs, ten evenly spaced methods, and for Storage, Compute,
Firestore and AI Platform a hand-picked file too
(`dev/subset-check/*.methods`: media, merge patches, pages, operations,
unions, the `apiVersion` header, streams), compared item by item with the
whole binding; the one-module form from the whole document with
`--methods` and from the pruned document compared byte for byte; every
one-module library compiled. Result of 2026-12-05:

every subset's pruned and one-module forms byte-identical, no unit of
unused schemas, nothing differing in code or missing, every library
compiled. AI Platform (`aiplatform.v1`, not packaged) from the snapshot
of the directory below. Lines: the one module's `.ml` and `.mli`.

| API | Methods file | Methods (added) | Schemas | Lines | Identical | Docs | No patch items | Other subresources | Code | Missing |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `discovery.v1` | even | 2 (0) | 5 | 1,296 | 47 | 0 | 0 | 0 | 0 | 0 |
| `storage.v1` | even | 10 (0) | 10 | 3,050 | 55 | 0 | 56 | 0 | 0 | 0 |
| `storage.v1` | features | 10 (0) | 9 | 4,383 | 118 | 1 | 8 | 0 | 0 | 0 |
| `pubsub.v1` | even | 10 (0) | 39 | 2,563 | 115 | 0 | 0 | 0 | 0 | 0 |
| `compute.v1` | even | 10 (0) | 37 | 4,364 | 143 | 0 | 2 | 0 | 0 | 0 |
| `compute.v1` | features | 11 (0) | 95 | 12,037 | 363 | 2 | 14 | 0 | 0 | 0 |
| `bigquery.v2` | even | 10 (0) | 166 | 15,308 | 496 | 2 | 40 | 0 | 0 | 0 |
| `secretmanager.v1` | even | 10 (0) | 30 | 2,030 | 95 | 0 | 0 | 0 | 0 | 0 |
| `run.v2` | even | 11 (1) | 76 | 6,907 | 255 | 0 | 0 | 2 | 0 | 0 |
| `iam.v1` | even | 11 (1) | 18 | 2,059 | 83 | 0 | 0 | 2 | 0 | 0 |
| `iamcredentials.v1` | even | 7 (0) | 11 | 744 | 37 | 0 | 0 | 0 | 0 | 0 |
| `sts.v1` | even | 5 (0) | 5 | 683 | 21 | 0 | 0 | 0 | 0 | 0 |
| `cloudresourcemanager.v3` | even | 11 (1) | 20 | 2,014 | 83 | 0 | 0 | 0 | 0 | 0 |
| `logging.v2` | even | 12 (2) | 24 | 2,409 | 92 | 0 | 0 | 2 | 0 | 0 |
| `firestore.v1` | even | 12 (2) | 55 | 3,914 | 185 | 0 | 0 | 2 | 0 | 0 |
| `firestore.v1` | features | 12 (2) | 49 | 3,551 | 163 | 0 | 0 | 2 | 0 | 0 |
| `datastore.v1` | even | 10 (0) | 48 | 3,137 | 146 | 0 | 0 | 0 | 0 | 0 |
| `cloudkms.v1` | even | 11 (1) | 24 | 3,335 | 119 | 0 | 0 | 0 | 0 | 0 |
| `cloudtasks.v2` | even | 10 (0) | 29 | 2,269 | 103 | 0 | 0 | 0 | 0 | 0 |
| `cloudscheduler.v1` | even | 10 (0) | 16 | 1,338 | 63 | 0 | 0 | 0 | 0 | 0 |
| `cloudfunctions.v2` | even | 10 (0) | 34 | 2,667 | 117 | 0 | 0 | 0 | 0 | 0 |
| `monitoring.v3` | even | 10 (0) | 81 | 6,849 | 259 | 0 | 0 | 0 | 0 | 0 |
| `artifactregistry.v1` | even | 12 (2) | 22 | 2,134 | 99 | 0 | 0 | 0 | 0 | 0 |
| `gmail.v1` | even | 10 (0) | 24 | 2,302 | 105 | 0 | 0 | 0 | 0 | 0 |
| `sheets.v4` | even | 10 (0) | 265 | 17,445 | 733 | 0 | 0 | 0 | 0 | 0 |
| `drive.v3` | even | 10 (0) | 21 | 3,645 | 63 | 0 | 42 | 0 | 0 | 0 |
| `aiplatform.v1` | even | 12 (2) | 133 | 9,695 | 391 | 0 | 0 | 0 | 0 | 0 |
| `aiplatform.v1` | features | 11 (2) | 192 | 12,933 | 533 | 0 | 0 | 0 | 0 | 0 |

The documentation differences are summaries naming schemas not kept;
"other subresources" are resources kept for a subresource, whose module
lists fewer.

**The directory**: the 528 files of the 2026-12-01 snapshot, ten evenly
spaced methods each, `--list-methods`, the pruned document, and the
one-module form from it and from the whole document with `--methods`
(not compiled): 523 pruned and generated, all byte-identical; 151 with a
poller's methods added, 28 with names recorded. The 5 others are not
documents but GitHub's HTML error pages saved under their names
(`contentwarehouse_v1`, `datalabeling_v1beta1`, `mybusinessqanda_v1`,
`poly_v1`, `rapidmigrationassessment_v1`): `not a JSON document`.

## The repository's subsets

`gen/subsets` lists the API versions generated in part into a layer's
library (`aiplatform:v1` into `services/vertexai/api`, the library
`gcloud-services.vertexai.api`), and `gen/methods/NAME.VERSION` their
methods; the Vertex AI layer brought them with an interim pruner,
`gen/prune.py`. Now `gen/update-spec.sh` prunes the fetched document with
`gcloud-gen --methods gen/methods/NAME.VERSION --source URL --prune`, and
`gen/gen-api.sh` generates the subset with `--methods` (which checks that
the committed document has every method listed) in its multi-file layout,
which stays (15,000 lines: as one module it would compile in seconds too,
but the layout works and its files are committed). `gen/methods/aiplatform.v1`
is accepted as it is (full ids, `#` comments).

Equivalence, on the snapshot's document (57da9a3e, 4.2 MB): `prune.py`'s
output is the committed `gen/spec/aiplatform.v1.json`; `gcloud-gen`'s
pruned document has the same 12 methods, the same 159 schemas and the
same bytes up to the record appended (source only: no method added, as
none of the 12 answers an operation, and no name recorded, the subset's
names being the whole binding's); `gen/gen-api.sh` from it leaves
`services/vertexai/api` unchanged, byte for byte. Where the two pruners
differ in general, `gcloud-gen` is the right one: `prune.py` followed
`$ref`s from a method's request and response only, and in schemas through
properties, items and additional properties, where `gcloud-gen` follows
any `$ref` (a parameter's, one nested elsewhere); `prune.py` would drop
the `operations.get` and `cancel` an operation's poller is chosen from,
and the generated method would lose its poller; and it records no names,
so a subset whose names differ from the whole binding's would get other
type names, silently.

## Rejected

- **Pruning after the front end** (the OpenAPI form, or openapi-gen's
  plan): openapi-gen has no `--keep` yet; the committed document would
  then be our OpenAPI form, which the annotations and `--list-methods`
  do not read; and the names would still come from the whole Discovery
  document.
- **Recording every name** in the pruned document: hundreds of entries
  for any subset, where the differences are none in 495 of 523 documents.
- **Leaving the poller's methods out** and recording their paths: a
  second mechanism for what keeping two methods does, and users of an
  operation generally want `operations.get` and `cancel` anyway.
- **Merge-patch items for the schemas a whole document's patch methods
  reach**: needs a record of those methods, for constructors no kept
  method uses.
- **One module without functors**, **`-linscan`** (a flag in the user's
  dune file), **an anonymous functor** (beta-reduced; worse), and
  **`.ml` only** (no `.mli`: the compiler infers the interface of 200,000
  lines, and odoc shows the internals).
- **Building the example in the repository**: its rule runs `gcloud-gen`
  as installed, with its data; in the tree the generator has no data
  (`gen/pages.json` and the annotations are passed by path), so it would
  need a rule of its own, not the one a user writes. It is built outside
  the repository against the installed packages (CI's `opam-install`,
  which also fetches the pruned document again and checks it is the one
  committed).
- **A network library** (cohttp, ocurl) for `--fetch`: a dependency of
  `gcloud-gen` for one download, where `curl` is on every system.

## What upstream's `--keep` could replace

openapi-gen plans a `--keep` (operations to keep, and the schemas they
reach) after its 0.1.0. It could replace the reachability walk over
schemas and the pruning of paths, in `Subset.build`, if run on the
converted document. It would not replace: the pruned Discovery document
(what users commit, and what `--fetch` writes), the selection's forms and
errors (Discovery ids), the poller's methods (`Discovery.standard_poller`
is gcloud's), or the names record (the names come from the Discovery
front end). The one-module form could move upstream as an emission mode
(`Shared`: units in dependency order, the functor wrapping, the hidden
internals), which would serve openapi-gen's other users.

## For the follow-up (the packages removed)

Done on 2026-12-05 (branch `trim-packages`): the 15 packages removed, the
callers on private subsets in `test/apis/` (multi-file, through
`gen/subsets` with public name `-`), CI's `whole-apis` job; see
`dev/RELEASE.md`, decision 3. What follows was the plan.

- In this repository, subsets go through `gen/subsets` and `gen/methods`
  (above): a line and a methods file, then `gen/update-spec.sh REV` with
  the pinned commit prunes the document and regenerates; the generated
  code is committed, and CI's regeneration check and the spec-update
  workflow cover it once its directory is added to their lists (they name
  `services/vertexai/api`). `gen/subsets` gives a directory, library and
  public name: a test's or a check's subset can be a library of its own
  there (multi-file, as `gen-api.sh` writes; a `-o` form would need a line
  in `gen-api.sh`). A rule running `%{exe:.../gen/src/main.exe}` with
  `--pages` and `--annotations` pointing into `gen/` (as
  `gen/test/subset/dune` does) is the other way, uncommitted.
- Names are the whole binding's: code using `Gcloud_compute_v1.Instances`
  becomes `Compute.Instances` (the library's name), nothing else. Two
  libraries generating the same API have incompatible types: one subset
  library per API, shared by the tests, checks and examples that use it.
- A one-module library is linked whole and compiled as one unit: keep a
  subset to the methods used. Compute's live check (`checks/compute`)
  calls about 25 methods of disks, firewalls, instances, machine types,
  networks, projects, regions, SSL policies and zones; its operations are
  Compute's own, polled at their `selfLink`: no method added.
- `gcloud-gen` reports the methods added (pollers) and when the library
  needs `gcloud.media`; `dev/subset-check.sh` compares any methods file
  with the whole binding (put it in `dev/subset-check/`).

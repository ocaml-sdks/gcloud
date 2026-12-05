# Generating the APIs you use

The `gcloud-api-*` packages cover a few of the Discovery directory's 311
APIs (preferred versions). The others are generated in your own dune
project by `gcloud-gen`, the generator of the packaged ones, with the same
runtime and runners: generation is how most APIs are used. You normally
generate only the methods you call, from a pruned Discovery document
committed with your code, as one module. A whole API can be generated too
(see below).

```sh
opam install gcloud-gen gcloud-lwt openapi-lwt-curl
```

`gcloud-gen` is installed with its data (`share/gcloud-gen`): the
pagination overrides and the annotations (the result types of long-running
operations, the proto3 presence of members) of the 311 preferred versions,
5.7 MB, made from the Discovery documents of December 2026 and
googleapis's protos. A document of another version or date still
generates: where an annotation does not match, the member is an option or
the operation's result is JSON. `--pages FILE` and `--annotations DIR`
replace them, `GCLOUD_GEN_DATA` moves them. `--merge-patch` gives an API
missing from the generator's list the patch constructors of merge patches
(`generated-api.md`, "Patches").

## The methods you call

List them in a file, one Discovery method id per line (here four methods
of Compute Engine, `compute:v1`):

```
# compute.methods
instances.list
instances.get
instances.insert
instances.delete
```

The API's prefix (`compute.instances.list`) may be written or left out,
`#` starts a comment, and an id ending with `*` takes every method it
starts (`instances.*`). `gcloud-gen --list-methods DOCUMENT` lists the ids
of a document, `gcloud-gen --list-methods --fetch compute v1` those of the
document it would fetch.

Then fetch the document, pruned to these methods:

```sh
gcloud-gen --fetch compute v1 --methods compute.methods
```

This writes `compute.v1.json` (160 kB here, instead of 6.4 MB) from
`googleapis/discovery-artifact-manager` at the snapshot of `gcloud-gen`'s
data (a third argument chooses the revision: a commit, `master`, or `live`
for the Discovery service). It is still a Discovery document, with only:

- the methods listed;
- the methods that poll their long-running operations: when a method
  returns an operation of the `operations.get` kind, the `get` and
  `cancel` methods of its operations' resource, which the operation's
  poller calls (`gcloud-gen` prints each method it adds, and why);
- the schemas these methods reach, through their requests, responses,
  members, items, maps and annotated operation results;
- a record of where it comes from (member `x-gcloud-gen`), with the type
  names that differ from those the whole document would give (rarely:
  where names would collide in the whole document), so that the
  generated code is the same as the whole binding's for these methods.

Commit it with the methods file, and generate the library with a `dune`
file like this one:

```dune
(rule
 (targets compute.ml compute.mli)
 (action
  (run
   gcloud-gen
   --methods
   %{dep:compute.methods}
   %{dep:compute.v1.json}
   -o
   compute)))

(library
 (name compute)
 (modules compute)
 (libraries gcloud.runtime jsont ptime))
```

`gcloud-gen DOCUMENT -o NAME` writes the binding as one module, `NAME.ml`
and `NAME.mli`, so the rule's targets are fixed and nothing needs
regenerating when the document changes. The module is `Compute` here: its
resources (`Compute.Instances`), schemas (`Compute.Instance`) and
endpoints are what the whole binding would have for these methods, under
the same names. The file turns warnings off at its top, so the library
needs no flags. `gcloud-gen` reports on its standard error what it
generated, and says when the methods upload or download media: then the
library also needs `gcloud.media`. With `--methods`, the rule fails if a
method listed is missing from the document. After changing the methods
file, fetch again.

The library is used like a packaged one:

```dune
(executable
 (name main)
 (modules main)
 (libraries compute gcloud-lwt openapi-lwt-curl lwt lwt.unix))
```

[examples/generate_subset](../examples/generate_subset/) is this,
complete: the instances of a zone.

With a whole document at hand, `gcloud-gen --methods FILE --prune OUT.json
DOCUMENT` writes the pruned one, and `gcloud-gen --methods FILE DOCUMENT -o
NAME` generates the methods from it directly: the same module as from the
pruned document. `gcloud-gen --fetch API VERSION` without `--methods`
fetches the whole document (as `gcloud-gen-fetch API VERSION` does).

## Costs

A generated binding takes time and memory to compile, which grow with its
methods and the schemas they reach. One module of Compute's methods, built
by dune as a library (bytecode and native, development profile, one job;
`dev/notes/subset.md`):

| Methods | Lines | Build | Peak memory |
| --- | ---: | ---: | ---: |
| 5 | 3,500 | 0.6 s | 95 MB |
| 50 | 25,000 | 2.6 s | 195 MB |
| 500 | 130,000 | 14 s | 870 MB |
| 1,025 (all) | 197,000 | 21 s | 1.3 GB |

Beyond a few hundred methods, one module takes too much memory, and dune
cannot spread its compilation over several cores: generate the whole API
in several modules instead (below), which builds all of Compute in 14 s
with eight jobs (4 cores, 8 threads; 75 s of CPU) and 115 MB per compiler,
51 s with one job. A program links one
module whole, but only the modules it uses of several: the resources it
calls and their schemas.

Types are those of the library that generates them: two libraries that
generate the same API (one with the methods it calls, another with
others) have distinct and incompatible types, and an `Instance.t` of one
is not an `Instance.t` of the other. In a project, generate each API
once, in one library with all the methods the project calls.

## A whole API, in several modules

```dune
(rule
 (with-stdout-to
  dune.inc.gen
  (run gcloud-gen --dune-inc %{dep:serviceusage.v1.json} gcloud_serviceusage_v1)))

(rule
 (alias regen)
 (action
  (diff dune.inc dune.inc.gen)))

(include dune.inc)
```

```sh
gcloud-gen-fetch serviceusage v1
touch dune.inc
dune build @regen --auto-promote
dune build
```

`gcloud-gen --dune-inc` writes the rule that generates the library, a
module per resource and per group of schemas (its files are listed, since
dune needs them before running it), and the `library` stanza; commit
`dune.inc` with the document, and run the `regen` alias again after
changing either or upgrading `gcloud-gen` (`dune build` fails on a stale
`dune.inc` with a missing or unexpected target). With `--methods FILE`, it
is limited to the methods of a file, as above. The library is
used like a packaged one:

```dune
(executable
 (name main)
 (libraries gcloud_serviceusage_v1 gcloud-lwt openapi-lwt-curl lwt.unix))
```

[examples/generate_api](../examples/generate_api/) is this, complete: the
services enabled in a project. Installed, a binding takes about 0.45 kB
per line of generated code (`dev/notes/size.md`).

## Adding an API to this repository

A line in `gen/apis` (`API VERSION`), then `gen/update-spec.sh REV` with
the pinned commit of `gen/spec/VERSION`: it fetches the document,
regenerates `api/`, the package's stanza in `dune-project` and its opam
file. The annotations are already in `gen/annotations` for the preferred
versions.

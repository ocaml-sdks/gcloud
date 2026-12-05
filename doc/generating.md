# Generating other APIs

The Discovery directory has 311 APIs (preferred versions); this
repository packages 23 of them (`gcloud-api-*`). Any other API version is
generated in your own dune project by `gcloud-gen`, the generator of the
packaged ones, with the same runtime and runners.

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

## In a dune project

Fetch the document (`gcloud-gen-fetch API VERSION [REV]`: from
`googleapis/discovery-artifact-manager` at the snapshot of `gcloud-gen`'s
data by default, `master`, or `live` for the Discovery service), next to a
`dune` file like this one (here Service Usage, as the library
`gcloud_serviceusage_v1`):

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

`gcloud-gen --dune-inc` writes the rule that generates the library (its
files are listed, since dune needs them before running it) and the
`library` stanza; commit `dune.inc` with the document, and run the `regen`
alias again after changing either or upgrading `gcloud-gen` (`dune build`
fails on a stale `dune.inc` with a missing or unexpected target). The
library is used like a packaged one:

```dune
(executable
 (name main)
 (libraries gcloud_serviceusage_v1 gcloud-lwt openapi-lwt-curl lwt.unix))
```

[examples/generate_api](../examples/generate_api/) is this, complete: the
services enabled in a project.

## Costs

A binding takes about 0.45 kB installed per line of generated code, and
compiles in seconds for a small API (Cloud Scheduler: 2,500 lines) to a
minute or two of CPU for the largest (AI Platform: 190,000 lines; Compute:
250,000, about 70 s of CPU, `dev/notes/size.md`). A program
links only the schemas of the resources it uses.

## Adding an API to this repository

A line in `gen/apis` (`API VERSION`), then `gen/update-spec.sh REV` with
the pinned commit of `gen/spec/VERSION`: it fetches the document,
regenerates `api/`, the package's stanza in `dune-project` and its opam
file. The annotations are already in `gen/annotations` for the preferred
versions.

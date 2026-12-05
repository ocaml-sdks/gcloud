# Size and compile time of the generated code (2026-12-01)

Input to the packaging decision (PLAN 6.4). Measured in a scratch dune
workspace (the generated code and a snapshot of the runtime), OCaml 5.4.0
without flambda, dune 3.24.0, an i7-1165G7 (4 cores, 8 threads), 30 GB.

Since 2026-12-05 (the packaging decision, `dev/RELEASE.md` decision 3)
only the eight API packages the service layers use remain (`api/`: 94,817
lines); the figures below for the others are of whole APIs a user may
generate.

**Load.** Other builds ran on the machine meanwhile (load average 8 to 45
on 8 threads). Times are upper bounds, CPU (user + system) less affected
than wall, and not comparable across rows taken at different loads: the
same cold build of Compute took 11 s wall and 67 s CPU at load 8, 49 s
and 102 s at load 30. Each figure says its load when known.

Documents: the Discovery directory's of 2026-12-01 (Compute: 1,018 methods,
2,248 schemas with the inline ones; the pinned `gen/spec` has 1,025 and
2,272), not the pinned specs, except where said. Cold builds: a fresh build
directory, dune's cache off, the runtime built
beforehand, `-j 8`, dev profile unless said. Lines: generated code before
ocamlformat (formatting adds about 40%: the committed Compute is 238,831
lines).

## Compute and AI Platform, by layout of the generated code

All targets of the library (`@all`: `.cma`, `.cmxa`, `.cmxs`, `.cmt`...).

| `compute:v1` | Lines | Wall | CPU | `.a` | `.cma` | `.cmt` | `.cmti` | `.cmxs` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Phase 0: types per resource module, duplicated (load not noted, lower) | 387,247 | 17 s | 100 s | 49 MB | 20 MB | 37 MB | 15 MB | 40 MB |
| one unit for all schemas (load ~50) | 125,473 (schemas) | killed after 20 min | | | | | | |
| one unit per schema (load ~45) | | 635 s | 1,094 s | | | | | |
| units of 100 schemas in dependency order (load ~18) | 168,040 | 15 s | 73 s | 19 MB | 8.5 MB | 15 MB | 6.9 MB | 15 MB |
| **kept: units by the resources using them, ≤ 100** (load 8) | 169,140 | 11 s | 67 s | 20 MB | 8.6 MB | 15 MB | 7.4 MB | 16 MB |
| same (load 30) | | 49 s | 102 s | | | | | |

| `aiplatform:v1` | Lines | Wall | CPU | `.a` | `.cma` | `.cmt` | `.cmti` | `.cmxs` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Phase 0 (load not noted, lower) | 234,988 | 19 s | 108 s | 38 MB | 13 MB | 25 MB | 11 MB | 31 MB |
| units of 100 in dependency order (load ~18) | 118,125 | 20 s | 76 s | 16 MB | 6.4 MB | 12 MB | 5.8 MB | 13 MB |
| **kept** (load ~10) | 119,265 | 26 s | 96 s | 16 MB | 6.4 MB | 12 MB | 6.0 MB | 13 MB |
| same (load 25) | | 62 s | 104 s | | | | | |

Bytecode alone (`.cma`) and native alone (`.cmxa`), kept layout, load 8:
Compute 8.4 s wall / 34 s CPU and 8.8 s / 45 s; AI Platform 7.9 s / 40 s
and 13 s / 50 s.

- Sharing the schemas halves the code and the artifacts: Phase 0 defined
  a type once per resource module using it.
- One unit for all schemas: that unit compiles in 6 s of CPU, but with
  OCaml 5.4 a reference into a submodule of a unit costs typing time
  quadratic in its number of submodules: each module using Compute's 2,248
  schemas took 5 s to type `Types.Address.t` (synthetic: 100 submodules
  0.01 s, 500 0.23 s, 2,000 2.55 s; `perf`: `Map.add` on `Ident`s). User
  code would pay it too.
- One unit per schema: about 0.15 s per compiler run at that load, even for
  an empty file, and three runs per unit.
- Kept versus dependency order: no difference measurable under this load;
  it is kept for linking (below).

## What a program links

Native executables (release profile, load ~8) linking `gcloud.runtime` and
`gcloud-api.compute_v1` (`libgcloud_compute_v1.a`: 20 MB):

| Program | Kept layout | Units of 100 in dependency order |
|---|---:|---:|
| runtime only (`base64_encode`) | 4.56 MB | 4.56 MB |
| `Firewalls.list` | 4.83 MB | 15.4 MB |
| `Firewall.make` | 4.62 MB | 11.8 MB |
| `Instances.get`, `Instance.make` and its encoding | 5.80 MB | 16.8 MB |
| 4 resources (`Instances`, `Disks`, `Networks`, `Firewalls`) | 6.45 MB | |

The kept layout groups the schemas by the exact set of resources using
them, so a program links the schemas of the resources it uses and no
others; the main module's aliases link nothing. Compute: 189 units for
2,248 types; AI Platform 174 for 1,956.

## Installed

`dune install` (release profile), kept layout: Compute 84 MB, AI Platform
68 MB. Compute: `.a` 19.9 MB, `.cmxs` 16.0, `.cmt` 15.2, `.cma` 8.6,
`.cmti` 7.4, `.mli` 5.4, `.ml` 4.3, `.cmi` 1.4, `.cmx` 1.2, `.cmxa` 0.4
(sources unformatted; the committed ones are formatted, about 40% more
lines).

## Totals

Final generator, scratch tree, dev profile (artifact sums, not an
install):

| | APIs | Lines | Build (wall / CPU) | `.a` | `.cmxs` | `.cmt` | `.cma` | `.cmti` | `.cmi` | `.cmx` + `.cmxa` | Sources |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| preferred versions | 311 | 2.32 M | 425 s / 1,532 s (load 12 to 22) | 306 MB | 260 MB | 234 MB | 127 MB | 112 MB | 24 MB | 18 MB | 113 MB |
| all versions | 523 | 5.49 M | 1,146 s / 3,552 s (two builds, load 12 to 25) | 715 MB | 599 MB | 538 MB | 294 MB | 258 MB | 53 MB | 38 MB | ~340 MB |

Estimated install (dev artifacts + sources + 6%, the ratio measured on
Compute: 84 MB installed for 79 MB of dev artifacts and sources): the
preferred versions **about 1.3 GB**, all versions about 3.0 GB. smaws:
727 MB for 169 AWS services, 4.3 MB each; here about 4.1 MB per API
version. Of an install, `.cmxs` (dynlink) is a fifth and `.cmt` a fifth:
a library declared `(no_dynlink)` would not build the first.

The generated tree is kept in `~/tmp/gcloud-scratch/allgen`
(sources only, its build deleted); `dev/genall.sh` regenerates and builds
such a tree, reporting failures per document (written after these
measurements, which used an equivalent scratch script).

Not measured: a formatted tree (more source lines, same artifacts), the
release profile beyond Compute and AI Platform, bytecode-only or
js_of_ocaml builds.

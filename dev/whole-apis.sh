#!/bin/sh
# dev/whole-apis.sh OUT [API VERSION]: the generator on whole APIs, as a
# user's project generates one (doc/generating.md, "A whole API, in several
# modules"). For each API version of dev/whole-apis (or the one given): its
# Discovery document fetched at the pinned snapshot (gen/spec/VERSION) by
# gcloud-gen --fetch, the library's rules written by gcloud-gen --dune-inc
# (a module per resource and per group of schemas), and the library built
# (bytecode and native), in the dune workspace OUT (on disk: about 2 GB of
# build for the list), with this repository's gcloud-gen (built here, its
# data from gen/: GCLOUD_GEN_DATA) and runtime/ and vendor/ (symlinks).
# Prints the time of each and the sizes; fails if one does not generate or
# build. JOBS (environment): dune's jobs, by default 4.
set -eu
[ $# -ge 1 ] || { echo "usage: dev/whole-apis.sh OUT [API VERSION]" >&2; exit 2; }
OUT=$1
shift
ROOT=$(cd "$(dirname "$0")/.." && pwd)
JOBS=${JOBS:-4}
REV=$(sed -n 's/^[^@]*@\([0-9a-f]*\) .*/\1/p' "$ROOT/gen/spec/VERSION")
[ -n "$REV" ] || { echo "cannot read the revision of gen/spec/VERSION" >&2; exit 1; }
(cd "$ROOT" && dune build -j "$JOBS" ./gen/src/main.exe)
mkdir -p "$OUT/bin" "$OUT/share/gcloud-gen"
OUT=$(cd "$OUT" && pwd)
cp -f "$ROOT/${DUNE_BUILD_DIR:-_build}/default/gen/src/main.exe" "$OUT/bin/gcloud-gen"
# gcloud-gen's data, as installed (share/gcloud-gen, gen/dune).
cp -f "$ROOT/gen/pages.json" "$OUT/share/gcloud-gen/pages.json"
cp -f "$ROOT/gen/spec/VERSION" "$OUT/share/gcloud-gen/discovery-version"
ln -sfn "$ROOT/gen/annotations" "$OUT/share/gcloud-gen/annotations"
export GCLOUD_GEN_DATA="$OUT/share/gcloud-gen" PATH="$OUT/bin:$PATH"
cp "$ROOT/dune-project" "$OUT/"
echo '(vendored_dirs vendor)' > "$OUT/dune"
ln -sfn "$ROOT/runtime" "$OUT/runtime"
ln -sfn "$ROOT/vendor" "$OUT/vendor"
mkdir -p "$OUT/api"
if [ $# -eq 2 ]; then list="$1 $2"; else list=$(grep -v '^#' "$ROOT/dev/whole-apis" | awk 'NF { print $1, $2 }'); fi
echo "$list" | while read -r name version; do
  dir=$OUT/api/$name.$version
  lib=$(printf 'gcloud_%s_%s' "$name" "$version" | tr -c 'a-zA-Z0-9_\n' _)
  mkdir -p "$dir"
  (cd "$dir" && gcloud-gen --fetch "$name" "$version" "$REV" > /dev/null)
  gcloud-gen --dune-inc "$dir/$name.$version.json" "$lib" > "$dir/dune.inc"
  echo '(include dune.inc)' > "$dir/dune"
done
cd "$OUT"
failed=0
for b in $(echo "$list" | awk '{ print $1 "." $2 }'); do
  lib=$(printf 'gcloud_%s' "$b" | tr -c 'a-zA-Z0-9_\n' _)
  start=$(date +%s)
  if dune build -j "$JOBS" "./api/$b/$lib.cma" "./api/$b/$lib.cmxa" > "api/$b.log" 2>&1; then
    r=ok
  else
    r=FAILED
    failed=$((failed + 1))
    cat "api/$b.log"
  fi
  lines=$(cat _build/default/api/"$b"/*.ml _build/default/api/"$b"/*.mli 2> /dev/null | wc -l | tr -d ' ')
  echo "$b: $r, $(($(date +%s) - start)) s, $(grep -c '^  [a-z_0-9]*\.mli\{0,1\}$' "api/$b/dune.inc") files, $lines lines"
done
[ "$failed" -eq 0 ] || { echo "$failed failed" >&2; exit 1; }

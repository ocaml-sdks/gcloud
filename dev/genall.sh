#!/bin/sh
# dev/genall.sh DOCS OUT [LIST]: generate a library for every Discovery
# document of DOCS (<api>_<version>.json, or those named in LIST, one
# <api>_<version> per line) into the dune workspace OUT (on disk: all 523
# documents take 350 MB of sources and 4 GB of build), build them (.cma and
# .cmxa), and list the documents that failed to generate or to compile.
# The workspace uses this repository's runtime/ and vendor/ (symlinks), and
# its dune-project with a package gcloud-genall more, of which each library
# is a sub-library (gcloud-genall.<library>).
# ANNOTATIONS (environment): the annotations directory, by default
# gen/annotations.
set -eu
DOCS=$1 OUT=$2 LIST=${3:-}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
ANN=${ANNOTATIONS:-$ROOT/gen/annotations}
(cd "$ROOT" && dune build ./gen/src/main.exe)
GEN=$ROOT/${DUNE_BUILD_DIR:-_build}/default/gen/src/main.exe
mkdir -p "$OUT/api"
cp "$ROOT/dune-project" "$OUT/"
printf '\n(package\n (name gcloud-genall)\n (allow_empty))\n' >> "$OUT/dune-project"
echo '(vendored_dirs vendor)' > "$OUT/dune"
ln -sfn "$ROOT/runtime" "$OUT/runtime"
ln -sfn "$ROOT/vendor" "$OUT/vendor"
targets=""
for f in "$DOCS"/*.json; do
  b=$(basename "$f" .json)
  [ -n "$LIST" ] && ! grep -qx "$b" "$LIST" && continue
  head -c 1 "$f" | grep -q '{' || { echo "not JSON: $b"; continue; }
  lib=$(printf 'gcloud_%s' "$b" | tr -c 'a-zA-Z0-9_\n' _)
  rm -rf "$OUT/api/$b"
  mkdir -p "$OUT/api/$b"
  if "$GEN" --pages "$ROOT/gen/pages.json" --annotations "$ANN" "$f" "$OUT/api/$b" "$lib" "gcloud-genall.$lib" > "$OUT/api/$b.log" 2>&1; then
    targets="$targets ./api/$b/$lib.cma ./api/$b/$lib.cmxa"
  else
    echo "generation failed: $b ($(tail -1 "$OUT/api/$b.log"))"
    rm -rf "$OUT/api/$b"
  fi
done
cd "$OUT"
# Failures are reported below, per document.
DUNE_BUILD_DIR=_build dune build $targets > build.log 2>&1 || true
n=0 failed=0
for t in $targets; do
  case $t in *.cmxa) ;; *) continue ;; esac
  n=$((n + 1))
  d=$(dirname "$t")
  lib=$(basename "$t" .cmxa)
  if [ ! -f "_build/default/$d/$lib.cma" ] || [ ! -f "_build/default/$d/$lib.cmxa" ]; then
    echo "compilation failed: $(basename "$d")"
    failed=$((failed + 1))
  fi
done
echo "$n generated, $failed failed to compile (errors: $OUT/build.log)"

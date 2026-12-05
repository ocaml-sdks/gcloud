#!/bin/sh
# dev/subset-check.sh [DISCOVERY.json...]: subsets (gcloud-gen --methods,
# dev/notes/subset.md) of each document (by default the packaged ones,
# gen/apis, and those of dev/whole-apis, fetched at the pinned snapshot,
# gen/spec/VERSION, into out/docs), checked against its whole binding. For each document, ten
# methods evenly spaced in its list (--list-methods), and the methods of
# dev/subset-check/API.VERSION.methods if there:
# - the multi-file subset's definitions against the whole binding's
#   (gen/test/subset/compare.exe: identical, differing in docs only, without
#   merge-patch items the whole binding has, differing in code, missing);
#   no unit of unused schemas;
# - the one-module form (-o) from the whole document with --methods, and
#   from the pruned document (--prune) without: the same bytes;
# - the one-module libraries compiled (bytecode and native; out/ is
#   vendored, so warnings and alerts are off there: gen/test/subset
#   compiles a one-module library with the development profile's flags).
# Results in dev/subset-check/out/ (git-ignored): summary.txt, and each
# comparison in full.
set -eu
cd "$(dirname "$0")/.."
TOP=$(pwd)
dune build ./gen/src/main.exe ./gen/test/subset/compare.exe
B=${DUNE_BUILD_DIR:-_build}/default
GEN=./$B/gen/src/main.exe
CMP=./$B/gen/test/subset/compare.exe
OUT=dev/subset-check/out
rm -rf "$OUT"
mkdir -p "$OUT/build"
OPTS="--pages gen/pages.json --annotations gen/annotations"
if [ $# -eq 0 ]; then
  REV=$(sed -n 's/^[^@]*@\([0-9a-f]*\) .*/\1/p' gen/spec/VERSION)
  mkdir -p "$OUT/docs"
  grep -v '^#' dev/whole-apis | awk 'NF { print $1, $2 }' | while read -r name version; do
    (cd "$OUT/docs" && "$TOP/$GEN" --fetch "$name" "$version" "$REV" > /dev/null)
  done
  set -- $(grep -v '^#' gen/apis | awk 'NF { printf "gen/spec/%s.%s.json ", $1, $2 }') \
    $(grep -v '^#' dev/whole-apis | awk 'NF { printf "'"$OUT"'/docs/%s.%s.json ", $1, $2 }')
fi
: > "$OUT/summary.txt"
for doc in "$@"; do
  name=$(sed -n 's/^  "name": "\(.*\)",$/\1/p' "$doc")
  version=$(sed -n 's/^  "version": "\(.*\)",\{0,1\}$/\1/p' "$doc")
  api=$name.$version
  dir=$OUT/$api
  mkdir -p "$dir/whole"
  # shellcheck disable=SC2086
  timeout 600 "$GEN" $OPTS --no-dune "$doc" "$dir/whole" lib lib > /dev/null
  "$GEN" --list-methods "$doc" > "$dir/ids"
  n=$(wc -l < "$dir/ids")
  awk -v n="$n" 'BEGIN { for (k = 0; k < 10; k++) pick[int(k * n / 10) + 1] = 1 }
    NR in pick' "$dir/ids" > "$dir/even.methods"
  kinds=even
  if [ -f "dev/subset-check/$api.methods" ]; then
    cp "dev/subset-check/$api.methods" "$dir/features.methods"
    kinds="even features"
  fi
  for kind in $kinds; do
    m=$dir/$kind.methods
    lib=$(printf 'subset_check_%s_%s_%s' "$name" "$version" "$kind" | tr -c 'a-z0-9_\n' _)
    mkdir -p "$dir/$kind" "$dir/$kind.pruned" "$OUT/build/$lib"
    # shellcheck disable=SC2086
    timeout 600 "$GEN" $OPTS --methods "$m" --no-dune "$doc" "$dir/$kind" lib lib > "$dir/$kind.log"
    "$CMP" "$dir/whole" "$dir/$kind" > "$dir/$kind.compare" || true
    unused=$(ls "$dir/$kind" | grep -c '^schemas_unused' || true)
    # shellcheck disable=SC2086
    timeout 600 "$GEN" $OPTS --methods "$m" "$doc" -o "$OUT/build/$lib/$lib" 2> "$dir/$kind.o.log"
    # shellcheck disable=SC2086
    "$GEN" $OPTS --methods "$m" --prune "$dir/$kind.json" "$doc"
    # shellcheck disable=SC2086
    timeout 600 "$GEN" $OPTS "$dir/$kind.json" -o "$dir/$kind.pruned/$lib" 2> /dev/null
    if cmp -s "$OUT/build/$lib/$lib.ml" "$dir/$kind.pruned/$lib.ml" \
      && cmp -s "$OUT/build/$lib/$lib.mli" "$dir/$kind.pruned/$lib.mli"; then
      same=byte-identical
    else
      same=DIFFERENT
    fi
    printf '(library\n (name %s)\n (libraries gcloud.runtime gcloud.media jsont ptime))\n' "$lib" > "$OUT/build/$lib/dune"
    printf '%s %s: %s methods (%s added), %s schemas, %s lines; %s unused units; pruned: %s; %s\n' \
      "$api" "$kind" \
      "$(sed -n 's/^  pruned document: \([0-9]*\) methods, .*/\1/p' "$dir/$kind.log")" \
      "$(grep -c '^  added' "$dir/$kind.log" || true)" \
      "$(sed -n 's/^  pruned document: [0-9]* methods, \([0-9]*\) schemas$/\1/p' "$dir/$kind.log")" \
      "$(cat "$OUT/build/$lib/$lib.ml" "$OUT/build/$lib/$lib.mli" | wc -l | tr -d ' ')" \
      "$unused" "$same" \
      "$(head -n 1 "$dir/$kind.compare")" | tee -a "$OUT/summary.txt"
  done
done
targets=$(for d in "$OUT"/build/*/; do
  l=$(basename "$d"); printf './%s/build/%s/%s.cma ./%s/build/%s/%s.cmxa ' "$OUT" "$l" "$l" "$OUT" "$l" "$l"
done)
# shellcheck disable=SC2086
if dune build -j 2 $targets 2> "$OUT/build.log"; then
  echo "compiled: all" | tee -a "$OUT/summary.txt"
else
  echo "compiled: FAILED (see $OUT/build.log)" | tee -a "$OUT/summary.txt"
fi

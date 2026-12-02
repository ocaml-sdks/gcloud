#!/bin/sh
# Regenerate api/ (one library per API version listed in gen/apis) from the
# Discovery documents in gen/spec/, and format it. The output is committed,
# so that building the packages needs neither the specs nor the generator.
set -eu
cd "$(dirname "$0")/.."
dune build ./gen/src/main.exe
GEN=./${DUNE_BUILD_DIR:-_build}/default/gen/src/main.exe
rm -rf _api.new
trap 'rm -rf _api.new' EXIT INT TERM
mkdir _api.new
grep -v '^#' gen/apis | while read -r name version; do
  [ -n "$name" ] || continue
  dir="_api.new/$name/$version"
  mkdir -p "$dir"
  lib=$(printf 'gcloud_%s_%s' "$name" "$version" | tr -c 'a-zA-Z0-9_\n' _)
  "$GEN" --pages gen/pages.json --annotations gen/annotations "gen/spec/$name.$version.json" "$dir" "$lib" "gcloud-api.$name.$version"
done
JOBS=$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)
find _api.new \( -name '*.ml' -o -name '*.mli' \) -print0 | xargs -0 -P "$JOBS" -n 20 ocamlformat --enable-outside-detected-project -i
rm -rf api && mv _api.new api

#!/bin/sh
# gen/update-spec.sh [REV]: update gen/spec/ to the Discovery documents of
# googleapis/discovery-artifact-manager at REV (a commit, default: the
# latest on master), for the API versions in gen/apis and gen/subsets (the
# latter pruned to their methods, gcloud-gen --methods
# gen/methods/NAME.VERSION --prune), and the examples' pruned documents;
# regenerate api/ and the subsets' directories, and print what changed in
# the interfaces: per API version, the schemas whose module was renamed
# (dev/tools/names_diff.py) and the files of api/ changed. Review the
# changes with git diff, then commit gen/spec, api/, the subsets'
# directories, examples/, dune-project and the opam files together.
set -eu
cd "$(dirname "$0")/.."
REV=${1:-master}
REPO=googleapis/discovery-artifact-manager
# Each download is tried again after any failure (a transient one breaks
# the scheduled update otherwise), 5 more times at most, with curl's
# backoff, within 2 minutes; each goes to a file, which curl starts again
# on a retry.
RETRY="--retry 5 --retry-all-errors --retry-max-time 120"
CMP=$(mktemp -d)
trap 'rm -rf "$CMP"' EXIT INT TERM
# With GITHUB_TOKEN (CI), the request is authenticated: unauthenticated
# ones from shared runners are often refused (rate limit).
curl -sfL $RETRY ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} "https://api.github.com/repos/$REPO/commits/$REV" -o "$CMP/commit.json" || { echo "cannot find $REPO@$REV" >&2; exit 1; }
info=$(cat "$CMP/commit.json")
SHA=$(printf '%s' "$info" | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1)
DATE=$(printf '%s' "$info" | sed -n 's/.*"date": "\([0-9-]*\)T.*/\1/p' | head -1)
[ -n "$SHA" ] || { echo "cannot parse the commit of $REPO@$REV" >&2; exit 1; }
echo "spec: $(cat gen/spec/VERSION) -> $REPO@$SHA ($DATE)"
dune build ./gen/src/main.exe
GEN=./${DUNE_BUILD_DIR:-_build}/default/gen/src/main.exe
mkdir "$CMP/old" "$CMP/new" "$CMP/gen_old" "$CMP/gen_new" "$CMP/out"
names() { # names DIR SPEC: the schema module names of SPEC into DIR
  b=$(basename "$2" .json)
  "$GEN" --pages gen/pages.json --annotations gen/annotations --names "$1/$b.names" "$2" "$CMP/out" x x > /dev/null
  rm -rf "$CMP/out" && mkdir "$CMP/out"
}
# gen/apis, then gen/subsets (NAME VERSION ... and a mark).
{ grep -v '^#' gen/apis; grep -v '^#' gen/subsets | awk 'NF { print $1, $2, "subset" }'; } | while read -r name version subset; do
  [ -n "$name" ] || continue
  f="gen/spec/$name.$version.json"
  if [ -f "$f" ]; then cp "$f" "$CMP/old/"; names "$CMP/gen_old" "$f"; fi
  curl -sfL $RETRY "https://raw.githubusercontent.com/$REPO/$SHA/discoveries/$name.$version.json" -o "$f.new" \
    || { echo "cannot fetch $name.$version" >&2; rm -f "$f.new"; exit 1; }
  if [ -n "$subset" ]; then
    # The document pruned to the subset's methods, its source recorded
    # (dev/notes/subset.md).
    "$GEN" --pages gen/pages.json --annotations gen/annotations \
      --methods "gen/methods/$name.$version" \
      --source "https://raw.githubusercontent.com/$REPO/$SHA/discoveries/$name.$version.json" \
      --prune "$f.pruned" "$f.new" \
      || { rm -f "$f.new" "$f.pruned"; exit 1; }
    mv "$f.pruned" "$f.new"
  fi
  mv "$f.new" "$f"
  if [ -f "$CMP/old/$name.$version.json" ]; then cp "$f" "$CMP/new/"; names "$CMP/gen_new" "$f"; fi
done
echo "$REPO@$SHA ($DATE)" > gen/spec/VERSION
# The examples' pruned documents (examples/*/NAME.methods beside
# NAME.VERSION.json) at the same snapshot: CI's opam-install job fetches
# them again with the installed gcloud-gen and compares.
TOP=$(pwd)
for m in examples/*/*.methods; do
  [ -f "$m" ] || continue
  d=$(dirname "$m") n=$(basename "$m" .methods)
  for f in "$d/$n".*.json; do
    [ -f "$f" ] || continue
    v=${f#"$d/$n."} && v=${v%.json}
    (cd "$d" && "$TOP/$GEN" --pages "$TOP/gen/pages.json" --annotations "$TOP/gen/annotations" \
      --fetch "$n" "$v" "$SHA" --methods "$n.methods" > /dev/null)
  done
done
./gen/gen-api.sh
python3 -I dev/tools/names_diff.py "$CMP"
# Interfaces (.mli) changed, added or removed, per API version.
git status --porcelain --untracked-files=all -- api $(grep -v '^#' gen/subsets | awk 'NF { print $3 }') | awk '$2 ~ /\.mli$/ { k = split($2, p, "/"); if (p[1] == "api") n[p[2] ":" p[3]]++; else n[substr($2, 1, length($2) - length(p[k]) - 1)]++ } END { for (k in n) print k ": " n[k] " interfaces changed" }' | sort

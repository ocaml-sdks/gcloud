#!/bin/sh
# gen/update-spec.sh [REV]: update gen/spec/ to the Discovery documents of
# googleapis/discovery-artifact-manager at REV (a commit, default: the
# latest on master), for the API versions in gen/apis, and regenerate api/.
# Review the changes with git diff, then commit gen/spec and api/ together.
set -eu
cd "$(dirname "$0")/.."
REV=${1:-master}
REPO=googleapis/discovery-artifact-manager
info=$(curl -sfL "https://api.github.com/repos/$REPO/commits/$REV") || { echo "cannot find $REPO@$REV" >&2; exit 1; }
SHA=$(printf '%s' "$info" | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1)
DATE=$(printf '%s' "$info" | sed -n 's/.*"date": "\([0-9-]*\)T.*/\1/p' | head -1)
[ -n "$SHA" ] || { echo "cannot parse the commit of $REPO@$REV" >&2; exit 1; }
echo "spec: $(cat gen/spec/VERSION) -> $REPO@$SHA ($DATE)"
grep -v '^#' gen/apis | while read -r name version; do
  [ -n "$name" ] || continue
  f="gen/spec/$name.$version.json"
  curl -sfL "https://raw.githubusercontent.com/$REPO/$SHA/discoveries/$name.$version.json" -o "$f.new" \
    || { echo "cannot fetch $name.$version" >&2; rm -f "$f.new"; exit 1; }
  mv "$f.new" "$f"
done
echo "$REPO@$SHA ($DATE)" > gen/spec/VERSION
./gen/gen-api.sh

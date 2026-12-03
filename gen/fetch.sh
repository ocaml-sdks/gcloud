#!/bin/sh
# gcloud-gen-fetch API VERSION [REV]: fetch the Discovery document of
# API:VERSION into API.VERSION.json, from googleapis/discovery-artifact-manager
# at REV: by default the snapshot gcloud-gen's annotations were made from
# (share/gcloud-gen/discovery-version), "master" for the latest, or "live"
# for the Discovery service itself.
set -eu
[ $# -ge 2 ] || { echo "usage: gcloud-gen-fetch API VERSION [REV|master|live]" >&2; exit 2; }
API=$1 VERSION=$2
REPO=googleapis/discovery-artifact-manager
if [ $# -ge 3 ]; then
  REV=$3
else
  DATA=${GCLOUD_GEN_DATA:-$(dirname "$0")/../share/gcloud-gen}
  REV=$(sed -n 's|^[^@]*@\([0-9a-f]*\).*|\1|p' "$DATA/discovery-version" 2>/dev/null || true)
  [ -n "$REV" ] || REV=master
fi
OUT=$API.$VERSION.json
if [ "$REV" = live ]; then
  URL="https://www.googleapis.com/discovery/v1/apis/$API/$VERSION/rest"
else
  URL="https://raw.githubusercontent.com/$REPO/$REV/discoveries/$API.$VERSION.json"
fi
curl -sfL "$URL" -o "$OUT.new" || { rm -f "$OUT.new"; echo "cannot fetch $URL" >&2; exit 1; }
mv "$OUT.new" "$OUT"
echo "$OUT: $URL"

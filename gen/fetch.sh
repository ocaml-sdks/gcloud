#!/bin/sh
# gcloud-gen-fetch API VERSION [REV]: fetch the Discovery document of
# API:VERSION into API.VERSION.json, from googleapis/discovery-artifact-manager
# at REV: by default the snapshot gcloud-gen's annotations were made from
# (share/gcloud-gen/discovery-version), "master" for the latest, or "live"
# for the Discovery service itself. The same as gcloud-gen --fetch API
# VERSION [REV], which also prunes it (--methods FILE).
set -eu
[ $# -ge 2 ] && [ $# -le 3 ] || { echo "usage: gcloud-gen-fetch API VERSION [REV|master|live]" >&2; exit 2; }
GEN=$(dirname "$0")/gcloud-gen
[ -x "$GEN" ] || GEN=gcloud-gen
exec "$GEN" --fetch "$@"
